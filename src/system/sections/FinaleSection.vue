<script setup lang="ts">
import { computed } from 'vue'
import { products as allProducts, type Product } from '../../content/products'
import { site } from '../../content/site'
import type { SectionSpecOf } from '../../content/blueprint'
import ProductGlyph from '../ui/ProductGlyph.vue'
import PlatformIcon from '../ui/PlatformIcon.vue'
import { handleDownload } from '../../composables/downloadToast'

const props = defineProps<{ spec: SectionSpecOf<'finale'>; index: number }>()
const emit = defineEmits<{ (e: 'navigate', key: string): void }>()

const p = computed(() => props.spec.props)

/** 快捷下载：蓝图 productIds 过滤，缺省全部产品的主下载入口 */
const quick = computed(() => {
  const ids = p.value.productIds
  const list: Product[] = ids && ids.length ? ids.map((id) => allProducts.find((x) => x.id === id)).filter((x): x is Product => !!x) : allProducts
  return list.map((product) => ({ product, link: product.downloads[0] }))
})
</script>

<template>
  <section class="finale scene-shell" data-scrollable>
    <p class="eyebrow">{{ p.eyebrow }}</p>

    <h2 class="finale-title">
      {{ p.titleLead }}<span class="grad-text">{{ p.titleAccent }}</span>{{ p.titleTail }}
    </h2>
    <p class="finale-sub">{{ p.subtitle }}</p>

    <div class="quick">
      <a
        v-for="q in quick"
        :key="q.product.id"
        class="q-btn"
        :href="q.link.href"
        :target="q.link.href.startsWith('http') ? '_blank' : undefined"
        :rel="q.link.href.startsWith('http') ? 'noopener noreferrer' : undefined"
        :download="q.link.href !== '#' && !q.link.href.startsWith('http') ? '' : undefined"
        @click="handleDownload($event, q.product, q.link)"
      >
        <span class="q-glyph"><ProductGlyph :id="q.product.glyph ?? q.product.id" /></span>
        <span class="q-text">
          <b>{{ q.product.name }}</b>
          <small>
            <PlatformIcon :name="q.link.platform" />
            {{ q.link.label }}
          </small>
        </span>
        <svg class="q-arrow" viewBox="0 0 16 16" width="15" height="15" fill="none" stroke="currentColor" stroke-width="1.9" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true">
          <path d="M8 2.5v11M3.5 9 8 13.5 12.5 9" />
        </svg>
      </a>
    </div>

    <div class="finale-actions">
      <button
        v-for="cta in p.actions"
        :key="cta.label"
        type="button"
        class="btn"
        :class="cta.variant === 'primary' ? 'btn-primary' : 'btn-ghost'"
        @click="emit('navigate', cta.target)"
      >
        <svg
          v-if="cta.icon === 'up'"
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
          <path d="M8 13.5v-11M3.5 7 8 2.5 12.5 7" />
        </svg>
        <svg
          v-else-if="cta.icon === 'down'"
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
        {{ cta.label }}
      </button>
    </div>

    <footer class="finale-foot mono">
      <span>{{ site.footer.left }}</span>
      <span>{{ site.footer.right }}</span>
    </footer>
  </section>
</template>

<style scoped>
.finale {
  display: flex;
  flex-direction: column;
  align-items: center;
  text-align: center;
  gap: 12px;
  max-height: calc(100svh - 158px);
  overflow-y: auto;
  scrollbar-width: none;
}

.finale::-webkit-scrollbar {
  display: none;
}

.finale-title {
  margin-top: 8px;
  font-size: clamp(30px, 4vw, 54px);
  font-weight: 800;
  line-height: 1.14;
  letter-spacing: -0.01em;
}

.finale-sub {
  font-size: 14.5px;
  color: var(--ink-soft);
}

.quick {
  display: grid;
  grid-template-columns: repeat(2, minmax(0, 1fr));
  gap: 12px;
  width: 100%;
  max-width: 680px;
  margin-top: clamp(8px, 2vh, 18px);
  text-align: left;
}

.q-btn {
  position: relative;
  display: flex;
  align-items: center;
  gap: 11px;
  padding: 11px 12px;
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

/* 悬停悬浮抬升只给鼠标设备；触屏不出现高亮填充 / 光晕 */
@media (hover: hover) and (pointer: fine) {
  .q-btn:hover {
    transform: translateY(-2px);
    border-color: var(--glass-edge-hi);
    background-color: var(--glass-float-hover);
    box-shadow: var(--shadow-float-hover);
  }

  .q-btn:hover .q-arrow {
    opacity: 1;
    transform: translateY(2px);
  }
}

.q-glyph {
  display: grid;
  place-items: center;
  width: 36px;
  height: 36px;
  flex: none;
  border-radius: var(--r-sm);
  overflow: hidden;
  color: var(--ink);
  background-color: var(--glass-btn);
  border: 1px solid var(--glass-edge);
}

.q-glyph :deep(.glyph-svg) {
  width: 20px;
  height: 20px;
}

.q-text {
  display: flex;
  flex-direction: column;
  gap: 3px;
  min-width: 0;
  flex: 1;
}

.q-text b {
  font-size: 13.5px;
  font-weight: 700;
  white-space: nowrap;
  overflow: hidden;
  text-overflow: ellipsis;
}

.q-text small {
  display: inline-flex;
  align-items: center;
  gap: 5px;
  font-size: 10.5px;
  color: var(--ink-dim);
  white-space: nowrap;
}

.q-text small :deep(.plat-svg) {
  width: 11px;
  height: 11px;
}

.q-arrow {
  flex: none;
  color: var(--ink-dim);
  opacity: 0.85;
  transition:
    transform 0.25s,
    opacity 0.25s;
}

.q-btn:active {
  transform: scale(0.985);
}

.finale-actions {
  display: flex;
  flex-wrap: wrap;
  justify-content: center;
  gap: 12px;
  margin-top: clamp(10px, 2vh, 18px);
}

.finale-foot {
  display: flex;
  flex-wrap: wrap;
  justify-content: center;
  gap: 6px 22px;
  margin-top: clamp(10px, 2.4vh, 24px);
  padding-top: 16px;
  border-top: 1px solid var(--line);
  width: min(900px, 100%);
  font-size: 10px;
  letter-spacing: 0.18em;
  color: var(--ink-faint);
}

@media (max-width: 560px) {
  .quick {
    grid-template-columns: 1fr;
  }
}

/* 触屏 / 窄屏：下载入口不做毛玻璃采样 */
@media (max-width: 768px), (pointer: coarse) {
  .q-btn {
    backdrop-filter: none;
    -webkit-backdrop-filter: none;
  }
}
</style>