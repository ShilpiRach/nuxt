<script setup lang="ts">
const { data } = await useAsyncData('slow-section', async () => {
  await new Promise((resolve) => setTimeout(resolve, 2000))
  return { resolvedAt: new Date().toISOString() }
})
</script>

<template>
  <div class="slow-section">
    <p>Deferred section resolved</p>
    <p>Resolved on the server at <time :data-resolved-at="data?.resolvedAt">{{ data?.resolvedAt }}</time></p>
  </div>
</template>
