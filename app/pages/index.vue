<script setup lang="ts">
const routes = [
  { to: '/dynamic', label: 'Request-time SSR with useFetch' },
  { to: '/products/widget-1', label: 'Dynamic route: Widget 1' },
  { to: '/products/unknown', label: 'Dynamic route: unknown slug (404)' },
  { to: '/middleware-check', label: 'Nitro middleware response header' },
  { to: '/form', label: 'Form POST to a Nitro server route' },
  { to: '/isr', label: 'SWR-cached page (route rule)' },
  { to: '/prerendered', label: 'Prerendered page (route rule)' },
  { to: '/streaming', label: 'Experimental streaming SSR and lazy data' },
  { to: '/legacy', label: 'Redirect /legacy to /' },
  { to: '/missing-page', label: 'Missing page (404)' },
]
const apis = ['/api/health', '/api/version', '/api/stream', '/brand/builder.svg']
</script>

<template>
  <section>
    <h1>Nuxt is running</h1>
    <p>
      A Nuxt 4 server-rendered app using the Nitro <code>node-server</code> preset.
      Each link below exercises one framework feature checked by <code>scripts/verify.ps1</code>.
    </p>
    <h2>Pages</h2>
    <ul>
      <li v-for="route in routes" :key="route.to">
        <NuxtLink :to="route.to" :external="route.to === '/legacy'">{{ route.label }}</NuxtLink>
        <code> {{ route.to }}</code>
      </li>
    </ul>
    <h2>Endpoints and assets</h2>
    <ul>
      <li v-for="path in apis" :key="path">
        <a :href="path">{{ path }}</a>
      </li>
    </ul>
  </section>
</template>
