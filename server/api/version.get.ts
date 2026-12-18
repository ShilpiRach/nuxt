export default defineEventHandler((event) => {
  const { versions } = useRuntimeConfig(event)
  return {
    app: 'nuxt',
    framework: 'nuxt',
    frameworkVersion: versions.nuxt,
    vueVersion: versions.vue,
    nitroVersion: versions.nitro,
    nitroPreset: 'node-server',
    runtime: 'node',
    runtimeVersion: process.versions.node,
  }
})
