<script setup lang="ts">
import tvehubIcon from '../../assets/products/tvehub.png'
import memoraIcon from '../../assets/products/memora.png'

const props = defineProps<{ id: string }>()

const icons: Record<string, string> = {
  tvehub: tvehubIcon,
  memora: memoraIcon,
}
</script>

<template>
  <img v-if="icons[props.id]" class="glyph-img" :src="icons[props.id]" alt="" aria-hidden="true" />
  <svg
    v-else
    class="glyph-svg"
    viewBox="0 0 24 24"
    width="24"
    height="24"
    fill="none"
    stroke="currentColor"
    stroke-width="1.5"
    stroke-linecap="round"
    stroke-linejoin="round"
    aria-hidden="true"
  >
    <template v-if="props.id === 'community'">
      <path d="M12 2.6l8.2 4.7v9.4L12 21.4l-8.2-4.7V7.3z" />
      <path d="M12 7.6l4 2.3v4.2l-4 2.3-4-2.3V9.9z" />
      <circle cx="12" cy="12" r="1.4" fill="currentColor" stroke="none" />
    </template>

    <template v-else-if="props.id === 'lqen'">
      <path d="M12 3 19.5 9 12 15 4.5 9z" />
      <path d="M4.5 13.2 12 19.8l7.5-6.6" />
      <circle cx="12" cy="9" r="1.3" fill="currentColor" stroke="none" />
    </template>

    <template v-else-if="props.id === 'uixder'">
      <rect x="3.6" y="3.6" width="6.8" height="6.8" rx="1.8" />
      <rect x="13.6" y="3.6" width="6.8" height="6.8" rx="1.8" />
      <rect x="3.6" y="13.6" width="6.8" height="6.8" rx="1.8" />
      <rect x="13.6" y="13.6" width="6.8" height="6.8" rx="1.8" />
      <path d="M10.4 7h3.2M10.4 17h3.2M7 10.4v3.2M17 10.4v3.2" />
    </template>

    <template v-else>
      <path d="M3.5 18.6 12 4l8.5 14.6z" />
      <path d="M12 4v14.6" />
      <path d="M7.3 12.4h9.4" />
    </template>
  </svg>
</template>

<style scoped>
.glyph-svg {
  display: block;
}

.glyph-img {
  display: block;
  width: 100%;
  height: 100%;
  object-fit: cover;
  border-radius: inherit;
}
</style>