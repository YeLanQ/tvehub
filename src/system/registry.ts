/**
 * L4 · 区块注册表：blueprint 的 `type` → 通用区块组件。
 * 新增一种区块类型（如 'gallery' / 'faq'）时：写组件 → 在这里登记 → 在 blueprint 里引用。
 */
import type { Component } from 'vue'
import type { SectionType } from '../content/blueprint'
import HeroSection from './sections/HeroSection.vue'
import FlashcardSection from './sections/FlashcardSection.vue'
import MatrixSection from './sections/MatrixSection.vue'
import ShowcaseSection from './sections/ShowcaseSection.vue'
import FinaleSection from './sections/FinaleSection.vue'

export const sectionRegistry: Record<SectionType, Component> = {
  hero: HeroSection,
  flashcards: FlashcardSection,
  matrix: MatrixSection,
  showcase: ShowcaseSection,
  finale: FinaleSection,
}