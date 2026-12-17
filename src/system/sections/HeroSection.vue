<script setup lang="ts">
import { computed } from 'vue'
import type { SectionSpecOf } from '../../content/blueprint'

const props = defineProps<{ spec: SectionSpecOf<'hero'>; index: number }>()
const emit = defineEmits<{ (e: 'navigate', key: string): void }>()

const p = computed(() => props.spec.props)
</script>

<template>
  <section class="hero scene-shell">
    <div class="hero-copy">
      <p class="eyebrow">{{ p.eyebrow }}</p>

      <h1 class="hero-title">
        <span class="line">{{ p.titleTop }}</span>
        <span class="line"><span class="grad-text">{{ p.titleMain }}</span><i v-if="p.titleDot" class="title-dot">{{ p.titleDot }}</i></span>
      </h1>

      <p class="hero-lead">
        <template v-for="(line, i) in p.lead" :key="i">
          {{ line }}<br v-if="i < p.lead.length - 1" />
        </template>
      </p>

      <div class="hero-cta">
        <button
          v-for="cta in p.ctas"
          :key="cta.label"
          type="button"
          class="btn"
          :class="cta.variant === 'primary' ? 'btn-primary' : 'btn-ghost'"
          @click="emit('navigate', cta.target)"
        >
          {{ cta.label }}
          <svg
            v-if="cta.icon === 'down'"
            viewBox="0 0 16 16"
            width="15"
            height="15"
            fill="none"
            stroke="currentColor"
            stroke-width="2"
            stroke-linecap="round"
            stroke-linejoin="round"
            aria-hidden="true"
          >
            <path d="M8 2.5v11M3.5 9 8 13.5 12.5 9" />
          </svg>
          <svg
            v-else-if="cta.icon === 'right'"
            viewBox="0 0 16 16"
            width="15"
            height="15"
            fill="none"
            stroke="currentColor"
            stroke-width="1.8"
            stroke-linecap="round"
            stroke-linejoin="round"
            aria-hidden="true"
          >
            <path d="M2.5 8h11M9 3.5 13.5 8 9 12.5" />
          </svg>
        </button>
      </div>

      </div>
  </section>
</template>

<style scoped>
.hero {
  display: flex;
  align-items: center;
  transform-style: preserve-3d;
}

.hero-copy {
  max-width: 720px;
  /* 静止时不施加 translateZ，避免 3D 透视栅格化让正文发虚；转场时由场景整体完成景深 */
}

.hero-title {
  margin-top: 22px;
  font-size: clamp(46px, 6.6vw, 96px);
  line-height: 1.04;
  font-weight: 800;
  letter-spacing: -0.02em;
}

.hero-title .line {
  display: block;
  white-space: nowrap;
}

.title-dot {
  font-style: normal;
  color: var(--ink);
}

.hero-lead {
  margin-top: 22px;
  max-width: 30em;
  font-size: clamp(14.5px, 1.25vw, 17px);
  line-height: 1.75;
  color: var(--ink-soft);
}

.hero-cta {
  display: flex;
  flex-wrap: wrap;
  gap: 12px;
  margin-top: 32px;
}

/* ---------- 响应式 ---------- */
@media (max-width: 640px) {
  .hero-title {
    margin-top: 16px;
  }
  .hero-lead br {
    display: none;
  }
}
</style>