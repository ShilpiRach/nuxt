import { randomUUID } from 'node:crypto'

export default defineEventHandler((event) => ({
  renderedAt: new Date().toISOString(),
  requestId: randomUUID(),
  requestHost: getRequestHost(event, { xForwardedHost: true }),
  requestProtocol: getRequestProtocol(event),
}))
