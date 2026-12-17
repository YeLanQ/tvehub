<template>
  <div class="backdrop" aria-hidden="true"></div>
</template>

<style scoped>
/* 极简背景：只有一块跟随主题的纯色（深色纯黑 / 浅色纯白） */
.backdrop {
  position: fixed;
  inset: 0;
  z-index: var(--z-backdrop);
  background: var(--bg);
  pointer-events: none;
}
</style>