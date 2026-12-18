/**
 * Minimal app-implemented cross-origin check for form POSTs. Nuxt and Nitro have no built-in CSRF
 * protection. Behind App Service Builder the app receives an internal `Host`, and the public host only
 * in `X-Forwarded-Host`, so callers pass `getRequestHost(event, { xForwardedHost: true })`.
 * Only the host (including port) is compared: the proxy terminates TLS, so the scheme seen by the app
 * can differ from the browser's.
 */
export function isSameOriginRequest(origin: string | undefined | null, requestHost: string | undefined | null): boolean {
  if (!origin || origin === 'null' || !requestHost) return false
  let parsed: URL
  try {
    parsed = new URL(origin)
  } catch {
    return false
  }
  if (parsed.protocol !== 'http:' && parsed.protocol !== 'https:') return false
  return parsed.host.toLowerCase() === requestHost.trim().toLowerCase()
}
