<template>
  <div class="layout">
    <header class="site-header">
      <NuxtLink to="/" class="brand">
        <img src="/brand/builder.svg" alt="" width="28" height="28">
        <span>App Service Builder · Nuxt sample</span>
      </NuxtLink>
    </header>
    <main class="content">
      <NuxtPage />
    </main>
  </div>
</template>

<style>
:root {
  color-scheme: light dark;
  font-family: system-ui, -apple-system, "Segoe UI", sans-serif;
  line-height: 1.5;
}
body {
  margin: 0;
}
.layout {
  max-width: 52rem;
  margin: 0 auto;
  padding: 1rem 1.5rem 3rem;
}
.site-header .brand {
  display: inline-flex;
  align-items: center;
  gap: 0.5rem;
  font-weight: 600;
  text-decoration: none;
  color: inherit;
}
code {
  font-size: 0.95em;
}
form {
  display: flex;
  flex-wrap: wrap;
  gap: 0.5rem;
  align-items: center;
}
</style>
