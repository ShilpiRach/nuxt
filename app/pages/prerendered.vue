<script setup lang="ts">
const { data } = await useAsyncData('prerendered-generated', () => Promise.resolve({ generatedAt: new Date().toISOString() }))
</script>

<template>
  <section>
    <h1>Prerendered at build time</h1>
    <p>
      The <code>/prerendered</code> route rule uses <code>prerender: true</code>. Nitro renders this page during
      <code>nuxt build</code> and serves the generated HTML as a static file.
    </p>
    <p>
      Generated at
      <time :data-generated-at="data?.generatedAt">{{ data?.generatedAt }}</time>
    </p>
  </section>
</template>
