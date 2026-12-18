export default defineEventHandler(async (event) => {
  const origin = getRequestHeader(event, 'origin')
  const requestHost = getRequestHost(event, { xForwardedHost: true })
  if (!isSameOriginRequest(origin, requestHost)) {
    throw createError({ statusCode: 403, statusMessage: 'Cross-origin form submission rejected' })
  }

  const body = await readBody<Record<string, unknown> | undefined>(event)
  const result = validateName(body?.name)
  const query = result.ok
    ? `greeting=${encodeURIComponent(result.name)}`
    : `error=${encodeURIComponent(result.error)}`
  return sendRedirect(event, `/form?${query}`, 303)
})
