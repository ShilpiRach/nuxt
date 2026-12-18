# App Service Builder: Nuxt sample

A standalone [Nuxt 4](https://nuxt.com/) server-rendered application used as a
framework-compatibility test fixture for
[Azure App Service Builder](https://builder.appservice.azure.com/docs/).
It builds with Nitro's default `node-server` preset and runs the generated
`.output/server/index.mjs` with Node.js 24. No database or external service is required.

**App Service Builder is in Private Preview.** Every feature below was verified locally,
both directly and behind a local simulation of the Builder reverse proxy. Nothing in this
repository has been verified on a hosted App Service Builder deployment yet.

Pinned versions: Nuxt **4.7.1**, Vue **3.5.47**, Nitro **2.14.0** (h3 1.15.11, Vite 8).

## Feature test matrix

| Feature | Route | How `scripts/verify.ps1` checks it | App Service Builder expectation |
|---|---|---|---|
| Home page and client bundle | `/` | 200, contains `Nuxt is running`, links to every route, `/_nuxt/` assets | Untested on Builder |
| Health check | `/api/health` | 200 JSON `{"status":"ok"}` | Untested on Builder |
| Version info | `/api/version` | `app`, `framework`, `frameworkVersion`, `runtimeVersion` present | Untested on Builder |
| SSR with `useFetch` → Nitro route | `/dynamic` (`/api/now`) | Server-rendered timestamp differs between two requests | Untested on Builder |
| Dynamic route + `createError` 404 | `/products/[slug]` | `widget-1` → 200; `unknown` → 404 rendered by custom `app/error.vue` | Untested on Builder |
| Custom 404 page | `/missing-page` | 404 with `Nuxt page not found` | Untested on Builder |
| Route-rule redirect | `/legacy` | 307 with `Location: /` | Untested on Builder |
| Nitro server middleware | `/middleware-check` | Response header `x-builder-apps-proxy: active` | Untested on Builder |
| Static asset from `public/` | `/brand/builder.svg` | 200 `image/svg+xml` | Untested on Builder |
| Form POST with Origin check (app-implemented) | `/form` → `POST /api/form` | Same-origin POST → 303 to `/form?greeting=Builder` and greeting renders; `Origin: https://evil.example` → 403; no `Origin` → 403 | Untested on Builder (expected to work: the check trusts `X-Forwarded-Host`) |
| Hybrid rendering: `swr` cache | `/isr` | Timestamp identical within the 10 s window; changes after it | Untested on Builder (in-memory, per replica) |
| Hybrid rendering: prerender | `/prerendered` | Build-time timestamp, stable and older than the verification run | Untested on Builder |
| Streaming SSR (experimental) | `/streaming` | Shell marker arrives ≥ 1 s before the response completes (~2 s deferred section) | Untested on Builder |
| Lazy / client-only data | `/streaming` (`/api/slow`) | Placeholder and `<ClientOnly>` fallback in SSR HTML; `/api/slow` responds | Untested on Builder |
| Streaming API (SSE) | `/api/stream` | 5 `tick` events, 500 ms apart; first bytes ≥ 1 s before completion | Untested on Builder |

### Notes on individual features

- **Form protection is implemented by this app, not by Nuxt.** Nuxt and Nitro have no
  built-in CSRF protection. `server/api/form.post.ts` compares the request `Origin` host
  with `getRequestHost(event, { xForwardedHost: true })`, which uses `X-Forwarded-Host`
  when present and otherwise `Host`. Only `host:port` is compared because the proxy
  terminates TLS, so the scheme Nitro sees can differ from the browser's. Requests
  without an `Origin` header are rejected. Browsers cannot set `X-Forwarded-Host` on
  cross-site requests, so trusting it here does not weaken the check, but only deploy
  this pattern behind a proxy that overwrites the header.
- **`/isr` uses the `swr: 10` route rule, not `isr`.** On the `node-server` preset the
  `isr` rule is a Vercel-specific hint and is not cached by Nitro; `swr` uses Nitro's
  in-memory cache. After expiry the first request may receive the stale page while
  the cache regenerates, so `verify.ps1` polls briefly. The cache is per process: with
  more than one replica, consecutive requests can hit different caches. Set
  **Maximum replicas = 1** when you need a deterministic demonstration.
- **Streaming SSR is experimental in Nuxt 4.7.** It is enabled with
  `experimental.ssrStreaming` and opted into only for `/streaming` through the
  `streaming: true` route rule; every other route sets `streaming: false` so its
  status code and headers are final before the body is sent. Nuxt disables streaming
  for crawler user agents, error responses, cached, redirected, and prerendered routes.
  Without this experimental flag Nuxt renders the full HTML before sending it.
- **What the lazy data on `/streaming` proves:** `useLazyFetch(..., { server: false })`
  and `<ClientOnly>` show that navigation is not blocked on slow data; the data is fetched
  by the browser after hydration. That is client-side deferral, not HTML streaming.
  The HTML streaming claim rests only on the timing assertion above.
- Prerendered pages and `public/` files are served by Nitro's static handler before
  server middleware, so they do not carry `x-builder-apps-proxy`.

## Repository structure

```text
app/                 Vue pages, components, root layout, and custom error page
server/api/          Nitro API routes (health, version, products, form, stream, slow, now)
server/middleware/   Response header middleware
server/utils/        Origin check, form validation, sample products
public/              Static assets
nuxt.config.ts       Node-server preset, route rules, and experimental streaming
builder.yaml         App Service Builder web component contract
scripts/verify.ps1   Local or deployed HTTP verification
test/                Node test runner unit and built-server integration tests
```

## Deploy to App Service Builder

The repository root contains `builder.yaml`:

```yaml
components:
  - name: web
    role: web
    platform: nodejs
    platformVersion: "24"
    path: /
    run:
      port: 3000
      start: NITRO_HOST=0.0.0.0 NITRO_PORT=3000 node .output/server/index.mjs
      healthCheckPath: /api/health
```

The build installs dependencies and runs `npm run build` (`nuxt build`). Nitro's node
server reads `NITRO_HOST`/`NITRO_PORT`, falling back to `HOST`/`PORT`; the manifest sets
both explicitly so the server binds to `0.0.0.0:3000`.

**Portal:** fork this repository, then in the App Service Builder portal create an app,
connect it to your fork's `main` branch with the repository root as the root directory,
and deploy.

**CLI:** follow the [Builder CLI quickstart](https://builder.appservice.azure.com/docs/quickstarts/builder-cli),
then create the app with your fork connected, for example:

```sh
builder app create --name <app-name> --subscription <subscription-id> \
  --resource-group <resource-group> --location <location> \
  --repository <your-github-account>/nuxt --branch main
```

Deploy it with `builder app deploy` (see `builder app deploy --help`), then run
`scripts/verify.ps1` against the app URL.

## Run locally

Requires Node.js 24 and npm.

```sh
npm ci
npm run build
NITRO_HOST=127.0.0.1 NITRO_PORT=3000 node .output/server/index.mjs
```

On Windows PowerShell set `$env:NITRO_PORT = '3000'` before `node .output/server/index.mjs`.
`npm run dev` starts the Nuxt development server for editing; do not use it to verify
deployment behavior.

## Tests

```sh
npm audit --omit=dev
npm run build
npm test
```

`npm test` runs unit tests for the origin check and form validation, and integration
tests that start the built server (Origin with `X-Forwarded-Host`, 404, redirect,
middleware header, and SSE chunk timing). Integration tests are skipped until
`npm run build` has run. Unit tests import TypeScript directly and require Node.js 24.

## Verify endpoints

With the built server running, use PowerShell 7:

```powershell
pwsh -NoProfile -File .\scripts\verify.ps1 -BaseUrl http://localhost:3000
pwsh -NoProfile -File .\scripts\verify.ps1 -BaseUrl https://<your-app-host>
```

The script takes about 30 seconds (it waits out the `swr` window), prints a `PASS` line
per check, throws on the first failure, and ends with `All Nuxt endpoint checks passed.`
It sends form POSTs with `Origin` set to the `-BaseUrl` origin.

## Proxy caveats observed locally

These were observed behind a local simulation of the App Service Builder proxy, not a
hosted deployment:

- The app receives an internal `Host`; the public host arrives in `X-Forwarded-Host`
  and the public scheme in `X-Forwarded-Proto: https`. Anything that builds absolute URLs
  or checks origins must read the forwarded headers (`getRequestHost(event, { xForwardedHost: true })`,
  `getRequestProtocol(event, { xForwardedProto: true })`).
- The proxy adds `Cache-Control: no-store, no-transform` when a response has none;
  `/isr` keeps its own `s-maxage=10, stale-while-revalidate` header.
- Streaming responses (`/streaming`, `/api/stream`) were delivered incrementally through
  the simulator. Long-lived streams can be closed by proxy idle timeouts (about 100 s).

## License

[MIT](LICENSE.md)
