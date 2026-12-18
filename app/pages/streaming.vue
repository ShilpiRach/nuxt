<script setup lang="ts">
const { data: deferred, status } = useLazyFetch('/api/slow', { server: false })
</script>

<template>
  <section>
    <h1>Streaming SSR</h1>
    <p>Streaming shell rendered</p>
    <p>
      This route opts in to Nuxt's experimental <code>ssrStreaming</code>. The server flushes the document shell and
      this text first, then streams the section below after its 2-second server-side <code>useAsyncData</code>
      resolves.
    </p>
    <SlowSection />

    <h2>Lazy client data</h2>
    <p>
      <code>useLazyFetch('/api/slow', { server: false })</code> does not block rendering. The browser requests the
      data after hydration, as a separate HTTP request.
    </p>
    <p v-if="status === 'success' && deferred">{{ deferred.message }} at {{ deferred.resolvedAt }}</p>
    <p v-else>Loading deferred data…</p>

    <ClientOnly>
      <p>Client-only content hydrated in the browser</p>
      <template #fallback>
        <p>Client-only fallback rendered on the server</p>
      </template>
    </ClientOnly>
  </section>
</template>
