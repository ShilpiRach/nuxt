param(
    [Parameter(Mandatory = $true)]
    [ValidatePattern("^https?://")]
    [string]$BaseUrl
)

$ErrorActionPreference = "Stop"
$base = $BaseUrl.TrimEnd("/")
$baseOrigin = ([Uri]$base).GetLeftPart([UriPartial]::Authority)
$startedAt = [DateTimeOffset]::UtcNow

$handler = [System.Net.Http.HttpClientHandler]::new()
$handler.AllowAutoRedirect = $false
$client = [System.Net.Http.HttpClient]::new($handler)
$client.Timeout = [TimeSpan]::FromSeconds(60)

function Assert-Response {
    param(
        [string]$Path,
        [int]$ExpectedStatus,
        [string]$ExpectedContent,
        [hashtable]$ExpectedHeaders = @{}
    )

    try {
        $response = Invoke-WebRequest -Uri "$base$Path" -SkipHttpErrorCheck -MaximumRedirection 0
    }
    catch {
        throw "Request to $Path failed: $($_.Exception.Message)"
    }

    if ($response.StatusCode -ne $ExpectedStatus) {
        throw "$Path returned $($response.StatusCode); expected $ExpectedStatus."
    }

    if ($ExpectedContent -and $response.Content -notmatch [regex]::Escape($ExpectedContent)) {
        throw "$Path did not contain expected content: $ExpectedContent"
    }

    foreach ($header in $ExpectedHeaders.GetEnumerator()) {
        $actual = $response.Headers[$header.Key] -join ","
        if ($actual -ne $header.Value) {
            throw "$Path header $($header.Key) was '$actual'; expected '$($header.Value)'."
        }
    }

    Write-Host "PASS $Path ($ExpectedStatus)"
    return $response
}

function Assert-Redirect {
    param(
        [string]$Path,
        [int]$ExpectedStatus,
        [string]$ExpectedLocation
    )

    $response = $client.GetAsync("$base$Path").GetAwaiter().GetResult()
    try {
        $statusCode = [int]$response.StatusCode
        $location = $response.Headers.Location.OriginalString
        if ($statusCode -ne $ExpectedStatus) {
            throw "$Path returned $statusCode; expected $ExpectedStatus."
        }
        if ($location -ne $ExpectedLocation) {
            throw "$Path redirected to '$location'; expected '$ExpectedLocation'."
        }
        Write-Host "PASS $Path ($ExpectedStatus -> $ExpectedLocation)"
    }
    finally {
        $response.Dispose()
    }
}

function Send-FormPost {
    param(
        [string]$Origin,
        [string]$Name
    )

    $request = [System.Net.Http.HttpRequestMessage]::new([System.Net.Http.HttpMethod]::Post, "$base/api/form")
    $fields = [System.Collections.Generic.Dictionary[string, string]]::new()
    $fields["name"] = $Name
    $request.Content = [System.Net.Http.FormUrlEncodedContent]::new($fields)
    if ($Origin) {
        [void]$request.Headers.TryAddWithoutValidation("Origin", $Origin)
    }
    return $client.SendAsync($request).GetAwaiter().GetResult()
}

function Measure-Stream {
    param(
        [string]$Path,
        [string]$FirstMarker,
        [string]$FinalMarker,
        [string]$ExpectedContentType
    )

    $request = [System.Net.Http.HttpRequestMessage]::new([System.Net.Http.HttpMethod]::Get, "$base$Path")
    $watch = [System.Diagnostics.Stopwatch]::StartNew()
    $response = $client.SendAsync($request, [System.Net.Http.HttpCompletionOption]::ResponseHeadersRead).GetAwaiter().GetResult()
    try {
        if ([int]$response.StatusCode -ne 200) {
            throw "$Path returned $([int]$response.StatusCode); expected 200."
        }
        $contentType = $response.Content.Headers.ContentType.MediaType
        if ($ExpectedContentType -and $contentType -ne $ExpectedContentType) {
            throw "$Path content type was '$contentType'; expected '$ExpectedContentType'."
        }

        $stream = $response.Content.ReadAsStreamAsync().GetAwaiter().GetResult()
        $buffer = [byte[]]::new(8192)
        $text = [System.Text.StringBuilder]::new()
        $firstAt = $null
        while (($read = $stream.Read($buffer, 0, $buffer.Length)) -gt 0) {
            [void]$text.Append([System.Text.Encoding]::UTF8.GetString($buffer, 0, $read))
            if ($null -eq $firstAt -and $text.ToString().Contains($FirstMarker)) {
                $firstAt = $watch.Elapsed.TotalSeconds
            }
        }
        $doneAt = $watch.Elapsed.TotalSeconds
        $body = $text.ToString()

        if ($null -eq $firstAt) {
            throw "$Path never returned the first marker '$FirstMarker'."
        }
        if (-not $body.Contains($FinalMarker)) {
            throw "$Path did not contain the final marker '$FinalMarker'."
        }
        $gap = $doneAt - $firstAt
        if ($gap -lt 1.0) {
            throw ("$Path appears buffered: first marker at {0:N2}s, complete at {1:N2}s (gap {2:N2}s < 1s)." -f $firstAt, $doneAt, $gap)
        }
        Write-Host ("PASS $Path streamed (first marker {0:N2}s, complete {1:N2}s)" -f $firstAt, $doneAt)
        return $body
    }
    finally {
        $response.Dispose()
    }
}

function Get-GeneratedAt {
    param([string]$Path)

    $response = Invoke-WebRequest -Uri "$base$Path" -SkipHttpErrorCheck
    if ($response.StatusCode -ne 200) {
        throw "$Path returned $($response.StatusCode); expected 200."
    }
    if ($response.Content -notmatch 'data-generated-at="([^"]+)"') {
        throw "$Path did not include a data-generated-at timestamp."
    }
    return $Matches[1]
}

try {
    # Common routes
    Assert-Response -Path "/" -ExpectedStatus 200 -ExpectedContent "Nuxt is running" | Out-Null
    Assert-Response -Path "/" -ExpectedStatus 200 -ExpectedContent "/_nuxt/" | Out-Null
    Assert-Response -Path "/api/health" -ExpectedStatus 200 -ExpectedContent '"status":"ok"' | Out-Null
    Assert-Response -Path "/api/version" -ExpectedStatus 200 -ExpectedContent '"app":"nuxt"' | Out-Null
    Assert-Response -Path "/api/version" -ExpectedStatus 200 -ExpectedContent '"framework":"nuxt"' | Out-Null
    Assert-Response -Path "/products/widget-1" -ExpectedStatus 200 -ExpectedContent "Widget 1" | Out-Null
    Assert-Response -Path "/products/unknown" -ExpectedStatus 404 -ExpectedContent "Nuxt page not found" | Out-Null
    Assert-Response -Path "/missing-page" -ExpectedStatus 404 -ExpectedContent "Nuxt page not found" | Out-Null
    Assert-Response -Path "/middleware-check" -ExpectedStatus 200 -ExpectedContent "Middleware check reached the Nuxt page" -ExpectedHeaders @{
        "x-builder-apps-proxy" = "active"
    } | Out-Null
    Assert-Response -Path "/brand/builder.svg" -ExpectedStatus 200 -ExpectedContent "<svg" -ExpectedHeaders @{
        "content-type" = "image/svg+xml"
    } | Out-Null
    Assert-Redirect -Path "/legacy" -ExpectedStatus 307 -ExpectedLocation "/"

    # Request-time SSR with useFetch: two renders must differ.
    $first = Assert-Response -Path "/dynamic" -ExpectedStatus 200 -ExpectedContent "Dynamic server-rendered page"
    Start-Sleep -Milliseconds 50
    $second = Invoke-WebRequest -Uri "$base/dynamic"
    $firstId = [regex]::Match($first.Content, 'data-rendered-at="([^"]+)"').Groups[1].Value
    $secondId = [regex]::Match($second.Content, 'data-rendered-at="([^"]+)"').Groups[1].Value
    if (-not $firstId -or $firstId -eq $secondId) {
        throw "/dynamic did not render new request-time data ('$firstId' then '$secondId')."
    }
    Write-Host "PASS /dynamic renders per request ($firstId -> $secondId)"

    # Form mutation with an app-implemented Origin check against X-Forwarded-Host (falls back to Host).
    Assert-Response -Path "/form" -ExpectedStatus 200 -ExpectedContent "Submit data to the server" | Out-Null
    $response = Send-FormPost -Origin $baseOrigin -Name "Builder"
    try {
        $location = $response.Headers.Location.OriginalString
        if ([int]$response.StatusCode -ne 303 -or $location -ne "/form?greeting=Builder") {
            $body = $response.Content.ReadAsStringAsync().GetAwaiter().GetResult()
            throw "Same-origin form POST returned $([int]$response.StatusCode) '$location'; expected 303 /form?greeting=Builder. Body: $body"
        }
    }
    finally {
        $response.Dispose()
    }
    Assert-Response -Path "/form?greeting=Builder" -ExpectedStatus 200 -ExpectedContent "Server received: Builder" | Out-Null
    Write-Host "PASS POST /api/form with Origin $baseOrigin (303 -> /form?greeting=Builder)"

    foreach ($badOrigin in @("https://evil.example", $null)) {
        $response = Send-FormPost -Origin $badOrigin -Name "Mallory"
        try {
            if ([int]$response.StatusCode -ne 403) {
                throw "Form POST with Origin '$badOrigin' returned $([int]$response.StatusCode); expected 403."
            }
        }
        finally {
            $response.Dispose()
        }
        $label = if ($badOrigin) { $badOrigin } else { "(none)" }
        Write-Host "PASS POST /api/form with Origin $label rejected (403)"
    }

    # Prerendered page: generated during the build, identical across requests.
    $pre1 = Get-GeneratedAt -Path "/prerendered"
    Start-Sleep -Seconds 1
    $pre2 = Get-GeneratedAt -Path "/prerendered"
    if ($pre1 -ne $pre2) {
        throw "/prerendered changed between requests ('$pre1' then '$pre2'); expected build-time output."
    }
    if ([DateTimeOffset]::Parse($pre1) -ge $startedAt) {
        throw "/prerendered timestamp $pre1 is not earlier than this verification run; expected build-time output."
    }
    Write-Host "PASS /prerendered served build-time HTML ($pre1)"

    # SWR route rule (swr: 10): cached within the window, regenerated after it.
    $isrA = Get-GeneratedAt -Path "/isr"
    Start-Sleep -Seconds 1
    $isrB = Get-GeneratedAt -Path "/isr"
    if ($isrA -ne $isrB) {
        # The first request may have served an expired entry from an earlier run and triggered regeneration.
        $isrA = $isrB
        Start-Sleep -Seconds 1
        $isrB = Get-GeneratedAt -Path "/isr"
    }
    if ($isrA -ne $isrB) {
        throw "/isr was not cached within its 10 s window ('$isrA' then '$isrB')."
    }
    Write-Host "PASS /isr cached within window ($isrA)"

    Start-Sleep -Seconds 11
    $isrC = $isrA
    for ($attempt = 0; $attempt -lt 4 -and $isrC -eq $isrA; $attempt++) {
        if ($attempt -gt 0) { Start-Sleep -Seconds 1 }
        $isrC = Get-GeneratedAt -Path "/isr"
    }
    if ($isrC -eq $isrA) {
        throw "/isr was not regenerated after its 10 s window (still '$isrA')."
    }
    Write-Host "PASS /isr regenerated after window ($isrA -> $isrC)"

    # Streaming API (SSE) and experimental streaming SSR.
    $events = Measure-Stream -Path "/api/stream" -FirstMarker '"chunk":1' -FinalMarker '"chunk":5' -ExpectedContentType "text/event-stream"
    $count = ([regex]::Matches($events, "event: tick")).Count
    if ($count -ne 5) {
        throw "/api/stream emitted $count events; expected 5."
    }
    Write-Host "PASS /api/stream emitted 5 events"

    $html = Measure-Stream -Path "/streaming" -FirstMarker "Streaming shell rendered" -FinalMarker "Deferred section resolved" -ExpectedContentType "text/html"
    if ($html -notmatch "Loading deferred data") {
        throw "/streaming did not server-render the lazy-data placeholder."
    }
    if ($html -notmatch "Client-only fallback rendered on the server") {
        throw "/streaming did not server-render the ClientOnly fallback."
    }
    Write-Host "PASS /streaming lazy-data placeholder and ClientOnly fallback rendered"

    $slow = Invoke-WebRequest -Uri "$base/api/slow"
    if ($slow.Content -notmatch "Deferred data loaded") {
        throw "/api/slow did not return the deferred data."
    }
    Write-Host "PASS /api/slow (lazy client data source)"
}
finally {
    $client.Dispose()
    $handler.Dispose()
}

Write-Host "All Nuxt endpoint checks passed."
