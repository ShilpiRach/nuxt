<script setup lang="ts">
const { data } = await useAsyncData('isr-generated', () => Promise.resolve({ generatedAt: new Date().toISOString() }))
</script>

<template>
  <section>
    <h1>SWR-cached page</h1>
    <p>
      The <code>/isr</code> route rule uses <code>swr: 10</code>. Nitro caches the rendered HTML in memory for
      10 seconds, then serves the stale copy once while it regenerates in the background.
    </p>
    <p>
      Generated at
      <time :data-generated-at="data?.generatedAt">{{ data?.generatedAt }}</time>
    </p>
  </section>
</template>
