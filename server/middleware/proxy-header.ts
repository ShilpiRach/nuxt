export default defineEventHandler((event) => {
  setResponseHeader(event, 'x-builder-apps-proxy', 'active')
})
