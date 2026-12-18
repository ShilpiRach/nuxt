import assert from 'node:assert/strict'
import { test } from 'node:test'
import { isSameOriginRequest } from '../server/utils/origin.ts'
import { validateName, MAX_NAME_LENGTH } from '../server/utils/form.ts'
import { findProduct } from '../server/utils/products.ts'

test('origin check accepts the forwarded public host regardless of scheme', () => {
  assert.equal(isSameOriginRequest('https://app.example.com', 'app.example.com'), true)
  assert.equal(isSameOriginRequest('http://localhost:9103', 'LOCALHOST:9103'), true)
})

test('origin check rejects other hosts, ports, and missing or opaque origins', () => {
  assert.equal(isSameOriginRequest('https://evil.example', 'app.example.com'), false)
  assert.equal(isSameOriginRequest('http://localhost:3103', 'localhost:9103'), false)
  assert.equal(isSameOriginRequest(undefined, 'app.example.com'), false)
  assert.equal(isSameOriginRequest('null', 'app.example.com'), false)
  assert.equal(isSameOriginRequest('file://app.example.com', 'app.example.com'), false)
})

test('form name validation', () => {
  assert.deepEqual(validateName('  Builder '), { ok: true, name: 'Builder' })
  assert.equal(validateName('').ok, false)
  assert.equal(validateName(42).ok, false)
  assert.equal(validateName('x'.repeat(MAX_NAME_LENGTH + 1)).ok, false)
})

test('product lookup', () => {
  assert.equal(findProduct('widget-1')?.name, 'Widget 1')
  assert.equal(findProduct('unknown'), undefined)
})
