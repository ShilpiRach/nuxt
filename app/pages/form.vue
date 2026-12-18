<script setup lang="ts">
const route = useRoute()
const greeting = computed(() => (typeof route.query.greeting === 'string' ? route.query.greeting : ''))
const error = computed(() => (typeof route.query.error === 'string' ? route.query.error : ''))
</script>

<template>
  <section>
    <h1>Form mutation</h1>
    <p>
      Submit data to the server. The browser posts this HTML form to the Nitro route
      <code>server/api/form.post.ts</code>, which checks the request origin and redirects back with HTTP 303.
    </p>
    <form method="post" action="/api/form">
      <label for="name">Name</label>
      <input id="name" name="name" maxlength="40" required autocomplete="off">
      <button type="submit">Send</button>
    </form>
    <p v-if="greeting" role="status">Server received: {{ greeting }}</p>
    <p v-if="error" role="alert">{{ error }}</p>
    <p>Do not submit sensitive information. Nothing is stored.</p>
  </section>
</template>
