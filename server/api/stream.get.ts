export default defineEventHandler((event) => {
  const stream = createEventStream(event)
  let closed = false
  stream.onClosed(() => {
    closed = true
  })

  void (async () => {
    for (let index = 1; index <= 5 && !closed; index++) {
      await stream.push({ event: 'tick', data: JSON.stringify({ chunk: index, sentAt: new Date().toISOString() }) })
      if (index < 5) await new Promise((resolve) => setTimeout(resolve, 500))
    }
    await stream.close()
  })()

  return stream.send()
})
