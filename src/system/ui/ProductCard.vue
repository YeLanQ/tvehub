<script setup lang="ts">
import type { Product } from '../../content/products'
import ProductGlyph from './ProductGlyph.vue'
import PlatformIcon from './PlatformIcon.vue'
import { handleDownload } from '../../composables/downloadToast'

const props = defineProps<{ product: Product; index: number }>()
</script>

<template>
  <article class="card">
    <header class="card-head">
      <span class="glyph">
        <ProductGlyph :id="props.product.glyph ?? props.product.id" />
      </span>
      <div class="ident">
        <h3 class="name">{{ props.product.name }}</h3>
        <p class="role">{{ props.product.role }}</p>
      </div>
      <span class="no mono">{{ String(props.index + 1).padStart(2, '0') }}</span>
    </header>

    <p class="tagline">{{ props.product.tagline }}</p>

    <div class="dl-row">
      <a
        v-for="link in props.product.downloads"
        :key="link.platform + link.label"
        class="dl-btn"
        :href="link.href"
        :target="link.href.startsWith('http') ? '_blank' : undefined"
        :rel="link.href.startsWith('http') ? 'noopener noreferrer' : undefined"
        :download="link.href !== '#' && !link.href.startsWith('http') ? '' : undefined"
        :aria-label="`${props.product.name} · ${link.label}`"
        @click="handleDownload($event, props.product, link)"
      >
        <PlatformIcon :name="link.platform" />
        <span class="dl-txt">
          <span class="dl-label">{{ link.label }}</span>
          <small v-if="link.note" class="dl-note">{{ link.note }}</small>
        </span>
        <svg
          v-if="link.store"
          class="dl-ico"
          viewBox="0 0 14 14"
          width="11"
          height="11"
          fill="none"
          stroke="currentColor"
          stroke-width="1.8"
          stroke-linecap="round"
          stroke-linejoin="round"
          aria-hidden="true"
        >
          <path d="M4 10 10 4M5.5 4H10v4.5" />
        </svg>
        <svg
          v-else
          class="dl-ico"
          viewBox="0 0 14 14"
          width="11"
          height="11"
          fill="none"
          stroke="currentColor"
          stroke-width="1.8"
          stroke-linecap="round"
          stroke-linejoin="round"
          aria-hidden="true"
        >
          <path d="M7 2v7.5M3.8 6.6 7 9.8l3.2-3.2M2.5 12h9" />
        </svg>
      </a>
    </div>
  </article>
</template>

<style scoped>
.card {
  display: flex;
  flex-direction: column;
  gap: 12px;
  padding: 18px 18px 16px;
  border-radius: var(--r-card);
  background-color: var(--glass-float);
  background-image: var(--glass-sheen);
  border: 1px solid var(--glass-edge);
  box-shadow: var(--shadow-float);
  backdrop-filter: blur(var(--glass-blur)) saturate(var(--glass-sat));
  -webkit-backdrop-filter: blur(var(--glass-blur)) saturate(var(--glass-sat));
  transition:
    transform 0.3s var(--ease-out),
    border-color 0.3s,
    background-color 0.3s,
    box-shadow 0.3s;
}

/* 悬停悬浮抬升只给鼠标设备；触屏不出现高亮填充 / 光晕 */
@media (hover: hover) and (pointer: fine) {
  .card:hover {
    transform: translateY(-2px);
    border-color: var(--glass-edge-hi);
    background-color: var(--glass-float-hover);
    box-shadow: var(--shadow-float-hover);
  }
}

.card-head {
  display: flex;
  align-items: center;
  gap: 12px;
}

.glyph {
  display: grid;
  place-items: center;
  width: 42px;
  height: 42px;
  flex: none;
  border-radius: var(--r-md);
  overflow: hidden;
  color: var(--ink);
  background-color: var(--glass-btn);
  background-image: var(--glass-sheen);
  border: 1px solid var(--glass-edge);
  box-shadow: var(--shadow-btn);
}

.ident {
  min-width: 0;
  flex: 1;
}

.name {
  font-size: 16.5px;
  font-weight: 700;
  letter-spacing: 0.01em;
  line-height: 1.25;
  white-space: nowrap;
}

.role {
  margin-top: 2px;
  font-size: 11px;
  letter-spacing: 0.14em;
  color: var(--ink-dim);
  white-space: nowrap;
}

.no {
  align-self: flex-start;
  font-size: 10.5px;
  letter-spacing: 0.1em;
  color: var(--ink-faint);
}

.tagline {
  font-size: 13px;
  color: var(--ink-soft);
  white-space: nowrap;
  overflow: hidden;
  text-overflow: ellipsis;
}

.dl-row {
  display: grid;
  grid-auto-flow: column;
  grid-auto-columns: minmax(0, 1fr);
  gap: 8px;
  margin-top: auto;
}

.dl-btn {
  display: inline-flex;
  align-items: center;
  justify-content: center;
  gap: 5px;
  min-height: 40px;
  padding: 4px 6px;
  border-radius: var(--r-sm);
  font-size: 12px;
  font-weight: 500;
  color: var(--ink);
  background-color: var(--glass-btn);
  background-image: var(--glass-sheen);
  border: 1px solid var(--glass-edge);
  box-shadow: var(--shadow-btn);
  backdrop-filter: blur(14px) saturate(var(--glass-sat));
  -webkit-backdrop-filter: blur(14px) saturate(var(--glass-sat));
  white-space: nowrap;
  transition:
    transform 0.25s var(--ease-out),
    background-color 0.25s,
    border-color 0.25s,
    box-shadow 0.25s,
    color 0.25s;
}

.dl-txt {
  display: flex;
  flex-direction: column;
  align-items: center;
  gap: 1px;
  min-width: 0;
  line-height: 1.15;
}

.dl-label {
  white-space: nowrap;
}

.dl-note {
  font-size: 10.5px;
  font-weight: 400;
  letter-spacing: 0.02em;
  color: var(--ink-dim);
  white-space: nowrap;
  transition: color 0.25s;
}

.dl-btn :deep(.plat-svg) {
  width: 12px;
  height: 12px;
  transition: color 0.25s;
}

.dl-ico {
  flex: none;
  opacity: 0.55;
  transition:
    opacity 0.25s,
    transform 0.25s;
}

/* 触屏上只保留按下的轻微缩放反馈，不出现高亮填充 / 光晕 */
@media (hover: hover) and (pointer: fine) {
  .dl-btn:hover {
    color: var(--ink);
    background-color: var(--glass-btn-hover);
    border-color: var(--glass-edge-hi);
    transform: translateY(-1px);
  }

  .dl-btn:hover .dl-ico {
    opacity: 1;
  }

  .dl-btn:hover .dl-note {
    color: inherit;
    opacity: 0.82;
  }
}

.dl-btn:active {
  transform: scale(0.97);
}

@media (max-width: 1180px) and (min-width: 641px) {
  .card {
    padding: 15px 15px 13px;
    gap: 9px;
  }
  .name {
    font-size: 15px;
  }
  .tagline {
    font-size: 12px;
  }
  .dl-btn {
    min-height: 36px;
    padding: 3px 9px;
    font-size: 12px;
  }
}

@media (max-width: 640px) {
  .dl-btn {
    gap: 4px;
    padding: 0 4px;
    font-size: 11.5px;
  }
  .dl-ico {
    display: none;
  }
}

/* 触屏 / 窄屏：卡片与按钮不做毛玻璃采样 */
@media (max-width: 768px), (pointer: coarse) {
  .card,
  .dl-btn {
    backdrop-filter: none;
    -webkit-backdrop-filter: none;
  }
}
</style>