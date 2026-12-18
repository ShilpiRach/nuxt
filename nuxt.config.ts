import { readFileSync } from 'node:fs'

function packageVersion(name: string): string {
  const manifest = new URL(`./node_modules/${name}/package.json`, import.meta.url)
  return JSON.parse(readFileSync(manifest, 'utf8')).version
}

export default defineNuxtConfig({
  compatibilityDate: '2026-12-01',
  devtools: { enabled: false },
  nitro: {
    preset: 'node-server',
  },
  experimental: {
    // Experimental in Nuxt 4.7. Enabled globally here, then opted in per route below.
    ssrStreaming: true,
  },
  routeRules: {
    '/**': { streaming: false },
    '/streaming': { streaming: true },
    '/legacy': { redirect: '/' },
    '/isr': { swr: 10 },
    '/prerendered': { prerender: true },
  },
  runtimeConfig: {
    versions: {
      nuxt: packageVersion('nuxt'),
      vue: packageVersion('vue'),
      nitro: packageVersion('nitropack'),
    },
  },
  app: {
    head: {
      title: 'App Service Builder: Nuxt sample',
      htmlAttrs: { lang: 'en' },
      link: [{ rel: 'icon', type: 'image/svg+xml', href: '/brand/builder.svg' }],
    },
  },
})
