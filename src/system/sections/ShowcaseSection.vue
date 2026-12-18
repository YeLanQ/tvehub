<script setup lang="ts">
import { computed } from 'vue'
import { products, findProduct } from '../../content/products'
import type { SectionSpecOf } from '../../content/blueprint'
import PlatformIcon from '../ui/PlatformIcon.vue'
import { handleDownload } from '../../composables/downloadToast'

const props = defineProps<{ spec: SectionSpecOf<'showcase'>; index: number }>()

const p = computed(() => props.spec.props)
const product = computed(() => findProduct(p.value.productId) ?? products[0])
const description = computed(() => p.value.description ?? product.value.summary ?? product.value.tagline)
const specs = computed(() => p.value.specs ?? product.value.specs ?? [])
</script>

<template>
  <section class="flagship scene-shell" data-scrollable>
    <div class="flag-copy">
      <p class="eyebrow">{{ p.eyebrow }}</p>

      <h2 class="flag-title">
        <span class="grad-text">{{ product.name }}</span>
      </h2>

      <p class="flag-desc">{{ description }}</p>

      <ul v-if="specs.length" class="specs">
        <li v-for="s in specs" :key="s">{{ s }}</li>
      </ul>

      <div class="console">
        <a
          v-for="link in product.downloads"
          :key="link.platform + link.label"
          class="dl-main"
          :href="link.href"
          :target="link.href.startsWith('http') ? '_blank' : undefined"
          :rel="link.href.startsWith('http') ? 'noopener noreferrer' : undefined"
          :download="link.href !== '#' && !link.href.startsWith('http') ? '' : undefined"
          @click="handleDownload($event, product, link)"
        >
          <span class="sheen" aria-hidden="true"></span>
          <span class="dl-ic"><PlatformIcon :name="link.platform" /></span>
          <span class="dl-meta">
            <b>{{ link.label }}</b>
            <small v-if="link.store || link.note">
              {{ link.store ? '在应用市场中打开' : '' }}<template v-if="link.store && link.note"> · </template>{{ link.note }}
            </small>
          </span>
          <span class="dl-go">
            {{ link.store ? '前往' : '下载' }}
            <svg v-if="link.store" viewBox="0 0 14 14" width="12" height="12" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true">
              <path d="M4 10 10 4M5.5 4H10v4.5" />
            </svg>
            <svg v-else viewBox="0 0 14 14" width="12" height="12" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true">
              <path d="M7 2v7.5M3.8 6.6 7 9.8l3.2-3.2M2.5 12h9" />
            </svg>
          </span>
        </a>
      </div>
    </div>
  </section>
</template>

<style scoped>
.flagship {
  display: grid;
  grid-template-columns: minmax(0, 1fr);
  align-items: center;
  max-height: calc(100svh - 158px);
  overflow-y: auto;
  scrollbar-width: none;
}

.flag-copy {
  width: min(620px, 100%);
}

.flagship::-webkit-scrollbar {
  display: none;
}

/* ---------- 3D 核心 ---------- */
.core-wrap {
  position: relative;
  justify-self: center;
  width: min(100%, 440px);
  aspect-ratio: 1;
  display: grid;
  place-items: center;
  perspective: 1100px;
}

.core-wrap::before {
  content: "";
  position: absolute;
  inset: 7%;
  border-radius: 50%;
  background: radial-gradient(circle, rgb(var(--accent-rgb) / 0.16), var(--glass) 46%, transparent 70%);
  border: 1px dashed rgb(var(--line-rgb) / 0.2);
  animation: disc-spin 70s linear infinite;
}

@keyframes disc-spin {
  to {
    transform: rotate(360deg);
  }
}

.core {
  position: relative;
  width: 76%;
  aspect-ratio: 1;
  transform-style: preserve-3d;
  animation: core-rig 26s linear infinite;
}

@keyframes core-rig {
  from {
    transform: rotateX(-18deg) rotateY(0deg);
  }
  to {
    transform: rotateX(-18deg) rotateY(360deg);
  }
}

.core-ring {
  position: absolute;
  left: 50%;
  top: 50%;
  border-radius: 50%;
  border: 1px solid rgb(var(--accent-rgb) / 0.45);
}

.ring-a {
  width: 100%;
  height: 100%;
  margin: -50% 0 0 -50%;
  transform: rotateX(74deg);
  box-shadow: 0 0 26px -6px rgb(var(--accent-rgb) / 0.55);
}

.ring-b {
  width: 80%;
  height: 80%;
  margin: -40% 0 0 -40%;
  transform: rotateY(70deg) rotateX(16deg);
  border-color: rgb(var(--accent-3-rgb) / 0.5);
  box-shadow: 0 0 22px -6px rgb(var(--accent-3-rgb) / 0.5);
}

.ring-c {
  width: 58%;
  height: 58%;
  margin: -29% 0 0 -29%;
  transform: rotateX(62deg) rotateZ(42deg);
  border-style: dashed;
  border-color: rgb(var(--accent-2-rgb) / 0.5);
}

.cube {
  position: absolute;
  left: 50%;
  top: 50%;
  width: 96px;
  height: 96px;
  margin: -48px 0 0 -48px;
  transform-style: preserve-3d;
  animation: cube-spin 17s linear infinite;
}

@keyframes cube-spin {
  from {
    transform: rotateX(0deg) rotateY(0deg);
  }
  to {
    transform: rotateX(360deg) rotateY(360deg);
  }
}

.face {
  position: absolute;
  inset: 0;
  border: 1px solid rgb(var(--accent-rgb) / 0.62);
  background: linear-gradient(135deg, rgb(var(--accent-rgb) / 0.14), rgb(var(--accent-rgb) / 0.03));
  box-shadow: inset 0 0 22px rgb(var(--accent-rgb) / 0.16);
}

.f-front {
  transform: translateZ(48px);
}
.f-back {
  transform: rotateY(180deg) translateZ(48px);
}
.f-right {
  transform: rotateY(90deg) translateZ(48px);
}
.f-left {
  transform: rotateY(-90deg) translateZ(48px);
}
.f-top {
  transform: rotateX(90deg) translateZ(48px);
  border-color: rgb(var(--accent-2-rgb) / 0.6);
}
.f-bottom {
  transform: rotateX(-90deg) translateZ(48px);
  border-color: rgb(var(--accent-3-rgb) / 0.55);
}

.core-orb {
  position: absolute;
  width: 150px;
  height: 150px;
  border-radius: 50%;
  background: radial-gradient(circle, var(--viz-orb), rgb(var(--accent-rgb) / 0.32) 34%, transparent 68%);
  filter: blur(8px);
  animation: orb-breathe 3.6s ease-in-out infinite;
  pointer-events: none;
}

@keyframes orb-breathe {
  0%,
  100% {
    transform: scale(0.92);
    opacity: 0.8;
  }
  50% {
    transform: scale(1.12);
    opacity: 1;
  }
}

.sat {
  position: absolute;
  width: 7px;
  height: 7px;
  border-radius: 50%;
  background: var(--accent-bright);
  box-shadow: 0 0 14px 3px rgb(var(--accent-rgb) / 0.85);
}

.sat-a {
  left: -3px;
  top: 50%;
}
.sat-b {
  right: 8%;
  top: 12%;
  background: var(--accent-warm);
  box-shadow: 0 0 14px 3px rgb(var(--accent-warm-rgb) / 0.8);
}
.sat-c {
  right: 16%;
  bottom: 10%;
  width: 5px;
  height: 5px;
  background: color-mix(in srgb, var(--accent-2) 55%, white);
  box-shadow: 0 0 14px 3px rgb(var(--accent-2-rgb) / 0.8);
}

.corner {
  position: absolute;
  width: 24px;
  height: 24px;
  border: 1px solid rgb(var(--line-rgb) / 0.45);
}

.corner.tl {
  left: 0;
  top: 0;
  border-right: 0;
  border-bottom: 0;
  border-top-left-radius: var(--r-xs);
}
.corner.tr {
  right: 0;
  top: 0;
  border-left: 0;
  border-bottom: 0;
  border-top-right-radius: var(--r-xs);
}
.corner.bl {
  left: 0;
  bottom: 0;
  border-right: 0;
  border-top: 0;
  border-bottom-left-radius: var(--r-xs);
}
.corner.br {
  right: 0;
  bottom: 0;
  border-left: 0;
  border-top: 0;
  border-bottom-right-radius: var(--r-xs);
}

.core-caption {
  position: absolute;
  bottom: 2px;
  left: 50%;
  transform: translateX(-50%);
  font-size: 9.5px;
  letter-spacing: 0.24em;
  color: var(--ink-dim);
  white-space: nowrap;
}

/* ---------- 文案与下载台 ---------- */
.flag-title {
  display: flex;
  align-items: baseline;
  gap: 14px;
  margin-top: 12px;
  font-size: clamp(38px, 4.6vw, 64px);
  font-weight: 800;
  line-height: 1.08;
  letter-spacing: -0.02em;
}

.flag-title em {
  font-style: normal;
  font-size: 13px;
  font-weight: 500;
  letter-spacing: 0.08em;
  color: var(--ink-soft);
  padding: 3px 10px;
  border-radius: var(--r-pill);
  border: 1px solid var(--line);
  background: transparent;
}

.flag-desc {
  margin-top: 14px;
  max-width: 34em;
  font-size: clamp(13.5px, 1.1vw, 15px);
  line-height: 1.75;
  color: var(--ink-soft);
}

.specs {
  display: flex;
  flex-wrap: wrap;
  gap: 8px;
  margin-top: 16px;
}

.specs li {
  padding: 5px 11px;
  border-radius: var(--r-pill);
  font-size: 11.5px;
  color: var(--ink-soft);
  background-color: var(--glass-btn);
  background-image: var(--glass-sheen);
  border: 1px solid var(--glass-edge);
  box-shadow: var(--shadow-btn);
  backdrop-filter: blur(12px) saturate(var(--glass-sat));
  -webkit-backdrop-filter: blur(12px) saturate(var(--glass-sat));
  white-space: nowrap;
}

.console {
  display: flex;
  flex-direction: column;
  gap: 10px;
  margin-top: 20px;
  max-width: 560px;
}

.dl-main {
  position: relative;
  display: flex;
  align-items: center;
  gap: 14px;
  padding: 10px 12px 10px 14px;
  border-radius: var(--r-panel);
  background-color: var(--glass-float);
  background-image: var(--glass-sheen);
  border: 1px solid var(--glass-edge);
  box-shadow: var(--shadow-float);
  backdrop-filter: blur(var(--glass-blur)) saturate(var(--glass-sat));
  -webkit-backdrop-filter: blur(var(--glass-blur)) saturate(var(--glass-sat));
  transition:
    transform 0.28s var(--ease-out),
    border-color 0.28s,
    background-color 0.28s,
    box-shadow 0.28s;
}

/* 悬停悬浮抬升只给鼠标设备；触屏只保留 :active 的轻微按压缩放 */
@media (hover: hover) and (pointer: fine) {
  .dl-main:hover {
    transform: translateX(4px);
    border-color: var(--glass-edge-hi);
    background-color: var(--glass-float-hover);
    box-shadow: var(--shadow-float-hover);
  }
}

.dl-main:active {
  transform: translateX(2px) scale(0.99);
}

.dl-ic {
  display: grid;
  place-items: center;
  width: 38px;
  height: 38px;
  flex: none;
  border-radius: var(--r-sm);
  color: var(--ink);
  background-color: var(--glass-btn);
  background-image: var(--glass-sheen);
  border: 1px solid var(--glass-edge);
  box-shadow: var(--shadow-btn);
}

.dl-ic :deep(.plat-svg) {
  width: 17px;
  height: 17px;
}

.dl-meta {
  display: flex;
  flex-direction: column;
  gap: 2px;
  min-width: 0;
  flex: 1;
}

.dl-meta b {
  font-size: 14.5px;
  font-weight: 700;
  letter-spacing: 0.02em;
  white-space: nowrap;
}

.dl-meta small {
  font-size: 10.5px;
  color: var(--ink-dim);
  white-space: nowrap;
  overflow: hidden;
  text-overflow: ellipsis;
}

.dl-go {
  display: inline-flex;
  align-items: center;
  gap: 6px;
  flex: none;
  height: 32px;
  padding: 0 13px;
  border-radius: var(--r-pill);
  font-size: 12.5px;
  font-weight: 700;
  color: var(--accent-ink);
  background: var(--accent);
  box-shadow: none;
}

/* ---------- 响应式 ---------- */
@media (max-width: 1024px) {
  .flagship {
    grid-template-columns: minmax(0, 0.72fr) minmax(0, 1.28fr);
    gap: 20px;
  }
}

@media (max-width: 760px) {
  .flagship {
    grid-template-columns: 1fr;
    align-content: center;
  }
  .core-wrap {
    display: none;
  }
  .dl-main:hover {
    transform: none;
  }
  .dl-go {
    padding: 0 11px;
  }
}

@media (max-width: 420px) {
  .dl-meta small {
    display: none;
  }
}

/* 触屏 / 窄屏：标签与下载条不做毛玻璃采样 */
@media (max-width: 768px), (pointer: coarse) {
  .specs li,
  .dl-main {
    backdrop-filter: none;
    -webkit-backdrop-filter: none;
  }
}
</style>