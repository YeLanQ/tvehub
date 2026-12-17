<script setup lang="ts">
import type { PlatformKey } from '../../content/products'

defineProps<{ name: PlatformKey }>()
</script>

<template>
  <svg
    class="plat-svg"
    viewBox="0 0 24 24"
    width="14"
    height="14"
    aria-hidden="true"
    fill="none"
    stroke="currentColor"
    stroke-width="1.7"
    stroke-linecap="round"
    stroke-linejoin="round"
  >
    <template v-if="name === 'windows'">
      <path
        d="M3 4.7 10.6 3.6v7.8H3zM11.9 3.4 21 2.1v9.3h-9.1zM3 12.6h7.6v7.8L3 19.3zM11.9 12.6H21v9.3l-9.1-1.3z"
        fill="currentColor"
        stroke="none"
      />
    </template>

    <template v-else-if="name === 'android'">
      <path d="M5.4 15.2v-2.4a6.6 6.6 0 0 1 13.2 0v2.4z" />
      <path d="M7.6 6.4 6.2 4.2M16.4 6.4l1.4-2.2" />
      <circle cx="9.4" cy="11.6" r="0.9" fill="currentColor" stroke="none" />
      <circle cx="14.6" cy="11.6" r="0.9" fill="currentColor" stroke="none" />
    </template>

    <template v-else-if="name === 'harmony'">
      <path d="M12 3.4c3.1 2.6 3.1 6 0 8.6-3.1-2.6-3.1-6 0-8.6z" />
      <path d="M12 12c3.1 2.6 3.1 6 0 8.6-3.1-2.6-3.1-6 0-8.6z" />
      <path d="M5.3 7.2c3.4.7 5.2 3.1 5.6 6.5-3.4-.7-5.2-3.1-5.6-6.5z" />
      <path d="M18.7 7.2c-3.4.7-5.2 3.1-5.6 6.5 3.4-.7 5.2-3.1 5.6-6.5z" />
    </template>

    <template v-else-if="name === 'linux'">
      <path d="M4.5 7.4 9.6 12l-5.1 4.6M12 16.6h7.5" />
    </template>

    <template v-else-if="name === 'web'">
      <circle cx="12" cy="12" r="8.4" />
      <ellipse cx="12" cy="12" rx="3.6" ry="8.4" />
      <path d="M3.6 12h16.8" />
    </template>

    <template v-else>
      <path d="M9 7.4 4.4 12 9 16.6M15 7.4l4.6 4.6L15 16.6M13.2 5.8l-2.4 12.4" />
    </template>
  </svg>
</template>

<style scoped>
.plat-svg {
  display: block;
  flex: none;
}
</style>