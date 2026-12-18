import assert from 'node:assert/strict'
import { spawn } from 'node:child_process'
import { existsSync } from 'node:fs'
import { request } from 'node:http'
import { createServer } from 'node:net'
import { fileURLToPath } from 'node:url'
import { after, before, test } from 'node:test'

const entry = new URL('../.output/server/index.mjs', import.meta.url)
const built = existsSync(entry)
let server
let port

function freePort() {
  return new Promise((resolve, reject) => {
    const probe = createServer()
    probe.once('error', reject)
    probe.listen(0, '127.0.0.1', () => {
      const { port: value } = probe.address()
      probe.close(() => resolve(value))
    })
  })
}

function send(path, { method = 'GET', headers = {}, body } = {}) {
  return new Promise((resolve, reject) => {
    const started = Date.now()
    const req = request({ host: '127.0.0.1', port, path, method, headers }, (res) => {
      const chunks = []
      let firstChunkAt
      res.on('data', (chunk) => {
        firstChunkAt ??= Date.now() - started
        chunks.push(chunk)
      })
      res.on('end', () => resolve({
        status: res.statusCode,
        headers: res.headers,
        body: Buffer.concat(chunks).toString('utf8'),
        firstChunkAt,
        completedAt: Date.now() - started,
      }))
    })
    req.on('error', reject)
    req.end(body)
  })
}

async function waitForHealth() {
  for (let attempt = 0; attempt < 100; attempt++) {
    try {
      const res = await send('/api/health')
      if (res.status === 200) return
    } catch {}
    await new Promise((resolve) => setTimeout(resolve, 100))
  }
  throw new Error('Nuxt server did not become healthy')
}

before(async () => {
  if (!built) return
  port = await freePort()
  server = spawn(process.execPath, [fileURLToPath(entry)], {
    env: { ...process.env, NITRO_HOST: '127.0.0.1', NITRO_PORT: String(port) },
    stdio: 'ignore',
  })
  await waitForHealth()
})

after(() => server?.kill())

const options = { skip: built ? false : 'run `npm run build` first' }
const form = (origin, forwardedHost) => ({
  method: 'POST',
  headers: {
    'content-type': 'application/x-www-form-urlencoded',
    ...(origin ? { origin } : {}),
    ...(forwardedHost ? { 'x-forwarded-host': forwardedHost } : {}),
  },
  body: 'name=Builder',
})

test('health and version', options, async () => {
  assert.deepEqual(JSON.parse((await send('/api/health')).body), { status: 'ok' })
  const version = JSON.parse((await send('/api/version')).body)
  assert.equal(version.app, 'nuxt')
  assert.match(version.frameworkVersion, /^4\./)
})

test('unknown product returns 404 and middleware sets proxy header', options, async () => {
  assert.equal((await send('/products/unknown')).status, 404)
  const res = await send('/middleware-check')
  assert.equal(res.headers['x-builder-apps-proxy'], 'active')
})

test('legacy route redirects home', options, async () => {
  const res = await send('/legacy')
  assert.equal(res.status, 307)
  assert.equal(res.headers.location, '/')
})

test('form accepts the forwarded public origin', options, async () => {
  const res = await send('/api/form', form('https://app.example.com', 'app.example.com'))
  assert.equal(res.status, 303)
  assert.equal(res.headers.location, '/form?greeting=Builder')
})

test('form rejects cross-origin and missing Origin', options, async () => {
  assert.equal((await send('/api/form', form('https://evil.example', 'app.example.com'))).status, 403)
  assert.equal((await send('/api/form', form(`http://127.0.0.1:${port}`, 'app.example.com'))).status, 403)
  assert.equal((await send('/api/form', form(undefined, 'app.example.com'))).status, 403)
})

test('event stream sends chunks before completing', options, async () => {
  const res = await send('/api/stream')
  assert.equal((res.body.match(/event: tick/g) ?? []).length, 5)
  assert.ok(res.completedAt - res.firstChunkAt >= 1000, `buffered: ${res.firstChunkAt}ms vs ${res.completedAt}ms`)
})
