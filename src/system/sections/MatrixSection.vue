<script setup lang="ts">
import { computed } from 'vue'
import { products as allProducts, type Product } from '../../content/products'
import type { SectionSpecOf } from '../../content/blueprint'
import ProductCard from '../ui/ProductCard.vue'

const props = defineProps<{ spec: SectionSpecOf<'matrix'>; index: number }>()
const p = computed(() => props.spec.props)

/** 展示哪些产品：蓝图 productIds 过滤，缺省全部 */
const list = computed<Product[]>(() => {
  const ids = p.value.productIds
  if (!ids || ids.length === 0) return allProducts
  return ids.map((id) => allProducts.find((x) => x.id === id)).filter((x): x is Product => !!x)
})

const compact = computed(() => p.value.density === 'compact')
</script>

<template>
  <section class="fleet scene-shell" :class="{ compact }" data-scrollable>
    <header class="fleet-head">
      <div>
        <p class="eyebrow">{{ p.eyebrow }}</p>
        <h2 class="h2 fleet-title">{{ p.title }}</h2>
      </div>
      <p class="fleet-sub">{{ p.subtitle }}</p>
    </header>

    <div class="grid">
      <ProductCard v-for="(item, i) in list" :key="item.id" :product="item" :index="i" />
    </div>
  </section>
</template>

<style scoped>
.fleet {
  display: flex;
  flex-direction: column;
  gap: clamp(14px, 2.2vh, 24px);
  max-height: calc(100svh - 158px);
  overflow-y: auto;
  scrollbar-width: none;
  padding-right: 2px;
}

.fleet::-webkit-scrollbar {
  display: none;
}

.fleet-head {
  display: flex;
  align-items: flex-end;
  justify-content: space-between;
  gap: 24px;
}

.fleet-title {
  margin-top: 10px;
}

.fleet-sub {
  max-width: 30em;
  padding-bottom: 4px;
  text-align: right;
  font-size: 13.5px;
  line-height: 1.6;
  color: var(--ink-dim);
}

.grid {
  display: grid;
  grid-template-columns: repeat(2, minmax(0, 1fr));
  gap: clamp(14px, 1.6vw, 20px);
}

@media (min-width: 761px) {
  .grid {
    align-items: start;
  }
}

.grid :deep(.card) {
  padding: 22px 22px 20px;
  gap: 14px;
}

.grid :deep(.glyph) {
  width: 46px;
  height: 46px;
  border-radius: calc(var(--r-md) + 1px);
}

.grid :deep(.glyph-svg) {
  width: 26px;
  height: 26px;
}

/* 紧凑密度：产品数量变多（≥4 款）时使用，由蓝图 matrix.density = 'compact' 开启 */
.fleet.compact .grid {
  grid-template-columns: repeat(3, minmax(0, 1fr));
  gap: 12px;
}

.fleet.compact .grid :deep(.card) {
  padding: 15px 15px 13px;
  gap: 9px;
}

.fleet.compact .grid :deep(.glyph) {
  width: 38px;
  height: 38px;
}

.fleet.compact .grid :deep(.glyph-svg) {
  width: 21px;
  height: 21px;
}

.fleet.compact .grid :deep(.tagline) {
  font-size: 12px;
}

@media (max-width: 1024px) {
  .fleet.compact .grid {
    grid-template-columns: repeat(2, minmax(0, 1fr));
  }
}

@media (max-width: 760px) {
  .fleet-head {
    flex-direction: column;
    align-items: flex-start;
    gap: 6px;
  }
  .fleet-sub {
    text-align: left;
    padding-bottom: 0;
    font-size: 12.5px;
  }
}

@media (max-width: 640px) {
  .grid,
  .fleet.compact .grid {
    grid-template-columns: 1fr;
  }
}
</style>