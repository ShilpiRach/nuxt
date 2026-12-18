<script setup lang="ts">
import type { NuxtError } from '#app'

const props = defineProps<{ error: NuxtError }>()
const notFound = computed(() => props.error?.statusCode === 404)

useHead({ title: notFound.value ? 'Nuxt page not found' : 'Nuxt error' })

function goHome() {
  clearError({ redirect: '/' })
}
</script>

<template>
  <main class="layout">
    <h1 v-if="notFound">Nuxt page not found</h1>
    <h1 v-else>Something went wrong</h1>
    <p>Status code: <code>{{ error?.statusCode }}</code></p>
    <button type="button" @click="goHome">Go to the home page</button>
  </main>
</template>
