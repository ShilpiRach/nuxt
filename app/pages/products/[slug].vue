<script setup lang="ts">
const route = useRoute()
const slug = String(route.params.slug)
const { data: product } = await useFetch(`/api/products/${encodeURIComponent(slug)}`)

if (!product.value) {
  throw createError({ statusCode: 404, statusMessage: 'Product not found', fatal: true })
}
</script>

<template>
  <section v-if="product">
    <h1>{{ product.name }}</h1>
    <p>{{ product.description }}</p>
    <p>Slug: <code>{{ product.slug }}</code></p>
  </section>
</template>
