<script setup lang="ts">
import type { SceneListItem } from '../../content/blueprint'

defineProps<{
  /** 下潜节点（由 blueprint 派生） */
  scenes: SceneListItem[]
  activeIndex: number
}>()

const emit = defineEmits<{ (e: 'go', index: number): void }>()
</script>

<template>
  <!-- 极简 HUD：只有一条悬浮导航 -->
  <header class="hud-top">
    <nav class="hud-nav" aria-label="场景导航">
      <button
        v-for="(s, i) in scenes"
        :key="s.key"
        type="button"
        class="nav-item"
        :class="{ active: i === activeIndex }"
        :aria-current="i === activeIndex ? 'true' : undefined"
        @click="emit('go', i)"
      >
        {{ s.navLabel || s.name }}
      </button>
    </nav>
  </header>
</template>

<style scoped>
.hud-top {
  position: fixed;
  top: 24px;
  left: 0;
  right: 0;
  z-index: var(--z-hud);
  display: flex;
  justify-content: center;
  padding: 0 16px;
  pointer-events: none;
}

.hud-nav {
  pointer-events: auto;
  display: inline-flex;
  align-items: center;
  gap: 2px;
  padding: 4px;
  border-radius: var(--r-pill);
  background-color: var(--glass-float-hover);
  background-image: var(--glass-sheen);
  border: 1px solid var(--glass-edge);
  box-shadow: var(--shadow-float);
  backdrop-filter: blur(var(--glass-blur)) saturate(var(--glass-sat));
  -webkit-backdrop-filter: blur(var(--glass-blur)) saturate(var(--glass-sat));
}

.nav-item {
  display: inline-flex;
  align-items: center;
  height: 34px;
  padding: 0 18px;
  border-radius: var(--r-pill);
  font-size: 13px;
  color: var(--ink-dim);
  white-space: nowrap;
  transition:
    color var(--dur-fast),
    background var(--dur-fast);
}

@media (hover: hover) and (pointer: fine) {
  .nav-item:hover {
    color: var(--ink);
  }
}

.nav-item.active {
  color: var(--accent-ink);
  font-weight: 600;
  background: var(--accent);
}

@media (max-width: 640px) {
  .hud-top {
    top: 14px;
  }
  .nav-item {
    height: 32px;
    padding: 0 13px;
    font-size: 12.5px;
  }
}

/* 触屏 / 窄屏：固定导航不做毛玻璃采样，滚动时不再每帧重算背景虚化 */
@media (max-width: 768px), (pointer: coarse) {
  .hud-nav {
    backdrop-filter: none;
    -webkit-backdrop-filter: none;
    background-color: color-mix(in srgb, var(--bg) 82%, var(--ink) 8%);
  }
}
</style>