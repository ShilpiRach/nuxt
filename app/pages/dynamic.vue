<script setup lang="ts">
const { data } = await useFetch('/api/now')
</script>

<template>
  <section>
    <h1>Dynamic server-rendered page</h1>
    <p>This page calls a Nitro server route with <code>useFetch</code> on every request.</p>
    <dl v-if="data">
      <dt>Rendered at</dt>
      <dd><time :data-rendered-at="data.renderedAt">{{ data.renderedAt }}</time></dd>
      <dt>Request ID</dt>
      <dd><code>{{ data.requestId }}</code></dd>
      <dt>Request host (X-Forwarded-Host aware)</dt>
      <dd><code>{{ data.requestHost }}</code></dd>
      <dt>Request protocol</dt>
      <dd><code>{{ data.requestProtocol }}</code></dd>
    </dl>
  </section>
</template>
