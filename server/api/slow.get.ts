export default defineEventHandler(async () => {
  await new Promise((resolve) => setTimeout(resolve, 2000))
  return { message: 'Deferred data loaded', resolvedAt: new Date().toISOString() }
})
