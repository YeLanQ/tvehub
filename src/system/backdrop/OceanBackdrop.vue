<template>
  <div class="backdrop" aria-hidden="true"></div>
</template>

<style scoped>
/* 背景层：单色底 + 低对比柔和光晕，为毛玻璃提供可折射的层次 */
.backdrop {
  position: fixed;
  inset: 0;
  z-index: var(--z-backdrop);
  pointer-events: none;
  background-color: var(--bg);
  background-image: var(--bd-ambient);
}
</style>