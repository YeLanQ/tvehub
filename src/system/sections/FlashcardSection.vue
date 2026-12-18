<script setup lang="ts">
/**
 * 闪卡时代 · 互动闪卡区块
 * ------------------------------------------------------------
 * 一句概念 → MCP 展开为概念白板 → 引擎 + 插件 + 技能做成互动闪卡。
 * 正面：实时嵌入 templates/ 下的 TVE 单页产物（iframe 懒挂载，轮询首帧标记后揭示）
 * 背面：概念白板（概念便签 → 白板节点 → 闪卡配方）
 * 交互：指针 3D 倾斜 / 翻面 / 叠放牌组切换 / ← → 键切换 / 放大体验
 */
import { computed, inject, onBeforeUnmount, onMounted, ref, watch, type Ref } from 'vue'
import type { SectionSpecOf } from '../../content/blueprint'
import { flashcards as allCards, type Flashcard } from '../../content/flashcards'

const props = defineProps<{ spec: SectionSpecOf<'flashcards'>; index: number }>()

const p = computed(() => props.spec.props)

/** 展示哪些闪卡：蓝图 cardIds 过滤，缺省全部 */
const cards = computed<Flashcard[]>(() => {
  const ids = p.value.cardIds
  if (!ids || ids.length === 0) return allCards
  const picked = ids.map((id) => allCards.find((c) => c.id === id)).filter((c): c is Flashcard => !!c)
  return picked.length ? picked : allCards
})

/** 当前台前的场景索引（App 注入）：非当前场景不挂载 iframe，避免首屏被模板拖慢 */
const sceneActive = inject<Ref<number>>('activeIndex', ref(-1))
const isSceneActive = computed(() => sceneActive.value === props.index)

const current = ref(0)
const activeCard = computed<Flashcard | undefined>(() => cards.value[current.value] ?? cards.value[0])
const flipped = ref(false)
const expanded = ref(false)

const pad = (n: number) => String(n).padStart(2, '0')

/* ---------- 模板按需挂载与首帧就绪探测 ----------
 * 单个 TVE 模板自带完整运行时与持续渲染的 WebGL 画布，移动端同时在跑多个会明显卡顿。
 * 因此任何时刻最多只保留一个 iframe：仅在场景台前、卡片正面朝上、未打开放大层时挂载；
 * 离开场景 / 翻到白板 / 切换卡片 / 放大体验时卸载，回来再重新载入。
 */

const deckFrameReady = ref(false)
const expandFrameReady = ref(false)

/** 触屏 / 窄屏：连白板背面、放大层打开期间也卸载 iframe，保证手机上任何时刻只跑一块画布 */
const lightPerf = ref(false)
let perfMq: MediaQueryList | null = null
function onPerfMqChange() {
  lightPerf.value = perfMq?.matches ?? false
}

/** 牌组正面 iframe 是否应该挂载：离开场景一律卸载；轻量模式下翻面 / 放大也卸载 */
const deckFrameOn = computed(() => {
  if (!isSceneActive.value) return false
  if (!lightPerf.value) return true
  return !flipped.value && !expanded.value
})

function templateSrc(card: Flashcard) {
  return './' + card.template.split('/').map(encodeURIComponent).join('/')
}

let probeTimer = 0
let readyTimer = 0

function clearProbe() {
  if (probeTimer) window.clearInterval(probeTimer)
  if (readyTimer) window.clearTimeout(readyTimer)
  probeTimer = 0
  readyTimer = 0
}

function probeBoot(el: HTMLIFrameElement, mark: () => void) {
  clearProbe()

  let win: Window | null = null
  let readable = false
  try {
    win = el.contentWindow
    readable = Boolean(win && win.document)
  } catch {
    readable = false
  }

  // 无法探测同源文档（例如直接以 file:// 打开产物）时，短暂等待后直接揭示
  if (!win || !readable) {
    readyTimer = window.setTimeout(mark, 700)
    return
  }

  const started = performance.now()
  probeTimer = window.setInterval(() => {
    let booted = false
    try {
      booted = Boolean((win as unknown as { __tvePreviewBooted?: boolean }).__tvePreviewBooted)
    } catch {
      booted = true
    }
    if (booted || performance.now() - started > 15000) {
      window.clearInterval(probeTimer)
      probeTimer = 0
      mark()
    }
  }, 120)
}

function onDeckFrameLoad(e: Event) {
  probeBoot(e.target as HTMLIFrameElement, () => (deckFrameReady.value = true))
}

function onExpandFrameLoad(e: Event) {
  probeBoot(e.target as HTMLIFrameElement, () => (expandFrameReady.value = true))
}

/** iframe 被卸载 / 换卡 / 进入放大层时复位就绪态，下次挂载重新走探测 */
function resetDeckFrame() {
  deckFrameReady.value = false
  clearProbe()
}

function resetExpandFrame() {
  expandFrameReady.value = false
  clearProbe()
}

watch(deckFrameOn, (on) => {
  if (!on) resetDeckFrame()
})

watch(expanded, (open) => {
  if (!open) resetExpandFrame()
})

/* ---------- 牌组切换 ---------- */

function select(i: number) {
  const n = cards.value.length
  if (!n) return
  const next = ((i % n) + n) % n
  if (next === current.value) return
  current.value = next
  flipped.value = false
  expanded.value = false
  resetDeckFrame()
  resetExpandFrame()
}

const nextCard = () => select(current.value + 1)
const prevCard = () => select(current.value - 1)

/** 叠牌槽位：当前 / 下一张（右上探出）/ 其余（左下探出或隐藏） */
function slotClass(i: number) {
  const n = cards.value.length
  if (i === current.value) return 'is-active'
  if (i === (current.value + 1) % n) return 'is-next'
  if (i === (current.value - 1 + n) % n) return 'is-prev'
  return 'is-hidden'
}

/* ---------- 流程步骤 ↔ 翻面联动 ---------- */

const activeStep = computed(() => (flipped.value ? 'board' : 'card'))

function onStep(key: string) {
  flipped.value = key === 'board'
}

/* ---------- 指针倾斜（与模板内部视差同向呼应） ---------- */

const deckStage = ref<HTMLElement | null>(null)
let finePointer = false
let reduceMotion = false

const clamp = (v: number, a: number, b: number) => Math.min(b, Math.max(a, v))

function onStageMove(e: PointerEvent) {
  const el = deckStage.value
  if (!el || !finePointer || reduceMotion || e.pointerType === 'touch') return
  const r = el.getBoundingClientRect()
  if (!r.width || !r.height) return
  const nx = clamp(((e.clientX - r.left) / r.width) * 2 - 1, -1, 1)
  const ny = clamp(((e.clientY - r.top) / r.height) * 2 - 1, -1, 1)
  el.style.setProperty('--ry', `${(nx * 4).toFixed(2)}deg`)
  el.style.setProperty('--rx', `${(-ny * 3.2).toFixed(2)}deg`)
}

function onStageLeave() {
  const el = deckStage.value
  if (!el) return
  el.style.setProperty('--ry', '0deg')
  el.style.setProperty('--rx', '0deg')
}

/* ---------- 放大体验 ---------- */

function openExpand() {
  resetExpandFrame()
  expanded.value = true
}

watch(expanded, (open) => {
  document.documentElement.style.overflow = open ? 'hidden' : ''
})

/* ---------- 键盘 ---------- */

const DIVE_KEYS = new Set(['ArrowDown', 'ArrowUp', 'PageDown', 'PageUp', ' ', 'Home', 'End'])

function onKeydown(e: KeyboardEvent) {
  if (!isSceneActive.value) return

  if (expanded.value) {
    if (e.key === 'Escape') {
      e.preventDefault()
      e.stopImmediatePropagation()
      expanded.value = false
      return
    }
    if (DIVE_KEYS.has(e.key)) {
      const t = e.target as HTMLElement | null
      if (e.key === ' ' && t && t.closest('button, a, input, textarea, select, [contenteditable]')) return
      e.preventDefault()
      e.stopImmediatePropagation()
    }
    return
  }

  const t = e.target as HTMLElement | null
  if (t && t.closest('input, textarea, select, [contenteditable]')) return

  if (e.key === 'ArrowLeft') {
    e.preventDefault()
    prevCard()
  } else if (e.key === 'ArrowRight') {
    e.preventDefault()
    nextCard()
  } else if (e.key === 'f' || e.key === 'F') {
    flipped.value = !flipped.value
  }
}

/* ---------- 生命周期 ---------- */

let pointerMq: MediaQueryList | null = null
function onPointerMqChange() {
  finePointer = pointerMq?.matches ?? false
}

onMounted(() => {
  pointerMq = window.matchMedia('(hover: hover) and (pointer: fine)')
  finePointer = pointerMq.matches
  pointerMq.addEventListener('change', onPointerMqChange)
  reduceMotion = window.matchMedia('(prefers-reduced-motion: reduce)').matches
  perfMq = window.matchMedia('(max-width: 768px), (pointer: coarse)')
  onPerfMqChange()
  perfMq.addEventListener('change', onPerfMqChange)
  window.addEventListener('keydown', onKeydown, true)
})

onBeforeUnmount(() => {
  pointerMq?.removeEventListener('change', onPointerMqChange)
  perfMq?.removeEventListener('change', onPerfMqChange)
  window.removeEventListener('keydown', onKeydown, true)
  clearProbe()
  document.documentElement.style.overflow = ''
})
</script>

<template>
  <section class="cards scene-shell" data-scrollable>
    <header class="cards-head">
      <div class="cards-head-main">
        <p class="eyebrow">{{ p.eyebrow }}</p>
        <h2 class="h2 cards-title">
          {{ p.titleLead }}<span class="grad-text">{{ p.titleAccent }}</span>{{ p.titleTail }}
        </h2>
      </div>
      <p class="cards-sub">{{ p.subtitle }}</p>
    </header>

    <div class="cards-body">
      <!-- 左栏：概念 → 白板 → 闪卡 三步流程 + 牌组选择 -->
      <aside class="cards-side">
        <ol class="flow" aria-label="闪卡流程">
          <li v-for="step in p.flow" :key="step.key" class="flow-item">
            <button
              type="button"
              class="flow-step"
              :class="{ on: step.key === activeStep }"
              :aria-pressed="step.key === activeStep"
              @click="onStep(step.key)"
            >
              <span class="flow-no mono">{{ step.no }}</span>
              <span class="flow-body">
                <span class="flow-line">
                  <b>{{ step.title }}</b>
                  <em v-if="step.tag" class="flow-tag">{{ step.tag }}</em>
                </span>
                <span class="flow-desc">{{ step.desc }}</span>
              </span>
            </button>
          </li>
        </ol>

        <nav class="picker" aria-label="选择闪卡">
          <button
            v-for="(card, i) in cards"
            :key="card.id"
            type="button"
            class="pick"
            :class="{ on: i === current }"
            :aria-current="i === current ? 'true' : undefined"
            @click="select(i)"
          >
            <span class="pick-no mono">{{ pad(i + 1) }}</span>
            <span class="pick-main">
              <b>{{ card.title }}</b>
              <small>{{ card.tag }}</small>
            </span>
            <svg class="pick-arrow" viewBox="0 0 16 16" width="13" height="13" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true">
              <path d="M2.5 8h11M9 3.5 13.5 8 9 12.5" />
            </svg>
          </button>
        </nav>

        <p class="side-hint">
          <span class="keys"><kbd>←</kbd><kbd>→</kbd></span>切换闪卡 · 移动指针感受视差
        </p>
      </aside>

      <!-- 右栏：3D 叠放闪卡牌组 -->
      <div class="deck">
        <div ref="deckStage" class="deck-stage" @pointermove="onStageMove" @pointerleave="onStageLeave">
          <div
            v-for="(card, i) in cards"
            :key="card.id"
            class="flashcard-frame"
            :class="[slotClass(i), { 'is-back': i === current && flipped }]"
          >
            <div class="tilt">
              <div class="flipper">
                <!-- 正面：实时互动模板 -->
                <section class="face front" @click="i === current ? undefined : select(i)">
                  <header class="bar">
                    <span class="bar-no mono">{{ pad(i + 1) }}</span>
                    <h3 class="bar-title">{{ card.title }}</h3>
                    <span class="bar-tag">{{ card.tag }}</span>
                    <span class="bar-spacer"></span>
                    <template v-if="i === current">
                      <button type="button" class="bar-btn" :aria-pressed="flipped" @click.stop="flipped = true">
                        <svg viewBox="0 0 16 16" width="12" height="12" fill="none" stroke="currentColor" stroke-width="1.7" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true">
                          <path d="M2.5 8a5.5 5.5 0 1 0 1.7-4M2.5 2.5V6H6" />
                        </svg>
                        白板
                      </button>
                      <button type="button" class="bar-btn icon" aria-label="放大体验" title="放大体验" @click.stop="openExpand">
                        <svg viewBox="0 0 16 16" width="12" height="12" fill="none" stroke="currentColor" stroke-width="1.7" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true">
                          <path d="M9.5 2.5h4v4M6.5 13.5h-4v-4M13.5 2.5 9 7M2.5 13.5 7 9" />
                        </svg>
                      </button>
                    </template>
                  </header>

                  <div class="view">
                    <iframe
                      v-if="i === current && deckFrameOn"
                      :key="card.id"
                      class="view-frame"
                      :src="templateSrc(card)"
                      :title="`${card.title} · 互动闪卡`"
                      allow="fullscreen"
                      @load="onDeckFrameLoad"
                    ></iframe>
                    <div v-if="!deckFrameReady" class="view-loading">
                      <span class="loading-dot"></span>正在载入闪卡模板
                    </div>
                    <span v-else-if="i === current" class="view-pill">移动指针 · 分层视差</span>
                  </div>

                  <footer class="bar foot">
                    <span class="foot-item"><i>插件</i>{{ card.recipe.plugin }}</span>
                    <span class="foot-item"><i>技能</i>{{ card.recipe.skills[0] }}</span>
                    <span class="bar-spacer"></span>
                    <span class="foot-hint">点「白板」翻面</span>
                  </footer>
                </section>

                <!-- 背面：概念白板 -->
                <section class="face back" @click="i === current && (flipped = false)">
                  <header class="bar">
                    <span class="bar-no mono">{{ pad(i + 1) }}</span>
                    <h3 class="bar-title">概念白板</h3>
                    <span class="bar-tag">MCP 生成</span>
                    <span class="bar-spacer"></span>
                    <button v-if="i === current" type="button" class="bar-btn" @click.stop="flipped = false">
                      <svg viewBox="0 0 16 16" width="12" height="12" fill="none" stroke="currentColor" stroke-width="1.7" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true">
                        <path d="M2.5 8a5.5 5.5 0 1 0 1.7-4M2.5 2.5V6H6" />
                      </svg>
                      回到闪卡
                    </button>
                  </header>

                  <div class="board-wrap">
                    <div class="board">
                      <div class="board-top">
                        <div class="note concept-note">
                          <span class="note-k">概念 · CONCEPT</span>
                          <p class="note-v">{{ card.concept }}</p>
                          <span class="note-sub">一句话灵感</span>
                        </div>

                        <div class="board-link" aria-hidden="true">
                          <span class="link-tag">MCP</span>
                          <span class="link-line"></span>
                          <span class="link-sub">转为白板</span>
                        </div>

                        <div class="note node-note">
                          <span class="note-k">白板 · {{ card.nodes.length }} 个节点</span>
                          <ul class="node-list">
                            <li v-for="(node, ni) in card.nodes" :key="node" :style="{ '--n': ni }">{{ node }}</li>
                          </ul>
                        </div>
                      </div>

                      <div class="board-flow" aria-hidden="true">
                        <span class="flow-dash"></span>
                        <span class="flow-cap">引擎 × 插件 × 技能</span>
                        <span class="flow-dash"></span>
                      </div>

                      <div class="board-bottom">
                        <div class="recipe">
                          <div class="recipe-row">
                            <span class="recipe-k">引擎</span>
                            <span class="recipe-v">{{ card.recipe.engine }}</span>
                          </div>
                          <div class="recipe-row">
                            <span class="recipe-k">插件</span>
                            <span class="recipe-v mono">{{ card.recipe.plugin }}</span>
                          </div>
                          <div class="recipe-row recipe-skills">
                            <span class="recipe-k">技能</span>
                            <span class="recipe-v">{{ card.recipe.skills.join(' · ') }}</span>
                          </div>
                        </div>
                        <p class="board-tip">{{ card.recipe.interaction }}</p>
                      </div>
                    </div>
                  </div>
                </section>
              </div>
            </div>
          </div>
        </div>

        <div class="deck-foot">
          <div class="deck-dots">
            <button
              v-for="(card, i) in cards"
              :key="card.id"
              type="button"
              class="dot-btn"
              :class="{ on: i === current }"
              :aria-label="`切换到 ${card.title}`"
              @click="select(i)"
            ></button>
          </div>
          <span class="deck-count mono">{{ pad(current + 1) }} / {{ pad(cards.length) }}</span>
          <span class="deck-spacer"></span>
          <div class="deck-arrows">
            <button type="button" class="arrow-btn" aria-label="上一张闪卡" @click="prevCard">
              <svg viewBox="0 0 16 16" width="13" height="13" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true">
                <path d="M13 8H3M7 4 3 8l4 4" />
              </svg>
            </button>
            <button type="button" class="arrow-btn" aria-label="下一张闪卡" @click="nextCard">
              <svg viewBox="0 0 16 16" width="13" height="13" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true">
                <path d="M3 8h10M9 4l4 4-4 4" />
              </svg>
            </button>
          </div>
        </div>
      </div>
    </div>
  </section>

  <!-- 放大体验：Teleport 到 body，避免被舞台的 3D 变换与裁剪影响 -->
  <Teleport to="body">
    <Transition name="expand">
      <div
        v-if="expanded && activeCard"
        class="expand"
        role="dialog"
        aria-modal="true"
        :aria-label="`${activeCard.title} · 放大体验`"
        @click.self="expanded = false"
        @wheel.prevent.stop
        @touchmove.prevent.stop
      >
        <div class="expand-card">
          <header class="expand-bar">
            <span class="bar-no mono">{{ pad(current + 1) }}</span>
            <b class="expand-title">{{ activeCard.title }}</b>
            <span class="bar-tag">{{ activeCard.tag }}</span>
            <span class="bar-spacer"></span>
            <button type="button" class="bar-btn" @click="expanded = false">关闭 <kbd>Esc</kbd></button>
          </header>
          <div class="expand-view">
            <iframe
              :key="`expand-${activeCard.id}`"
              class="view-frame"
              :src="templateSrc(activeCard)"
              :title="`${activeCard.title} · 放大体验`"
              allow="fullscreen"
              @load="onExpandFrameLoad"
            ></iframe>
            <div v-if="!expandFrameReady" class="view-loading">
              <span class="loading-dot"></span>正在载入闪卡模板
            </div>
            <span v-else class="view-pill">移动指针 · 感受分层视差</span>
          </div>
          <footer class="expand-foot">
            <span class="expand-meta"><i>插件</i>{{ activeCard.recipe.plugin }} · {{ activeCard.recipe.skills.join(' / ') }}</span>
            <span class="foot-hint">点击画面互动 · ← → 切换闪卡</span>
          </footer>
        </div>
      </div>
    </Transition>
  </Teleport>
</template>

<style scoped>
.cards {
  display: flex;
  flex-direction: column;
  gap: clamp(10px, 2vh, 20px);
  max-height: calc(100svh - 158px);
  overflow-y: auto;
  scrollbar-width: none;
  /* 给叠牌外探的卡角留出内边距：滚动容器按 padding box 裁切，留白不足会把探出的卡角切掉 */
  padding-inline: 14px;
}

.cards::-webkit-scrollbar {
  display: none;
}

/* ---------- 标题区 ---------- */

.cards-head {
  display: flex;
  align-items: flex-end;
  justify-content: space-between;
  gap: 24px;
  flex: none;
}

.cards-title {
  margin-top: 10px;
}

.cards-sub {
  max-width: 30em;
  padding-bottom: 4px;
  text-align: right;
  font-size: 13.5px;
  line-height: 1.6;
  color: var(--ink-dim);
}

/* ---------- 主体两栏 ---------- */

.cards-body {
  display: grid;
  grid-template-columns: minmax(248px, 300px) minmax(0, 1fr);
  gap: clamp(20px, 3.4vw, 52px);
  align-items: center;
  flex: none;
}

.cards-side {
  display: flex;
  flex-direction: column;
  gap: 14px;
  min-width: 0;
}

/* ---------- 三步流程 ---------- */

.flow {
  margin: 0;
  padding: 0;
  list-style: none;
  border-top: 1px solid var(--line);
}

.flow-item {
  border-bottom: 1px solid var(--line);
}

.flow-step {
  display: flex;
  align-items: flex-start;
  gap: 12px;
  width: 100%;
  padding: 11px 2px;
  text-align: left;
  cursor: pointer;
}

.flow-no {
  flex: none;
  display: grid;
  place-items: center;
  width: 26px;
  height: 26px;
  border-radius: 50%;
  border: 1px solid var(--line-strong);
  font-size: 10px;
  letter-spacing: 0;
  color: var(--ink-dim);
  transition:
    background-color var(--dur-mid) var(--ease-out),
    border-color var(--dur-mid),
    color var(--dur-mid);
}

.flow-step.on .flow-no {
  background: var(--accent);
  border-color: transparent;
  color: var(--accent-ink);
}

.flow-body {
  display: flex;
  flex-direction: column;
  gap: 2px;
  min-width: 0;
}

.flow-line {
  display: flex;
  align-items: center;
  flex-wrap: wrap;
  gap: 4px 8px;
}

.flow-line b {
  font-size: 14px;
  font-weight: 700;
  letter-spacing: 0.01em;
  color: var(--ink-soft);
  transition: color var(--dur-mid);
}

.flow-step.on .flow-line b {
  color: var(--ink);
}

.flow-tag {
  font-style: normal;
  font-family: var(--font-mono);
  font-size: 9.5px;
  letter-spacing: 0.08em;
  padding: 1px 7px;
  border-radius: var(--r-pill);
  border: 1px solid var(--line);
  color: var(--ink-dim);
  white-space: nowrap;
  transition:
    border-color var(--dur-mid),
    color var(--dur-mid);
}

.flow-step.on .flow-tag {
  border-color: var(--line-strong);
  color: var(--ink);
}

.flow-desc {
  font-size: 12px;
  line-height: 1.5;
  color: var(--ink-dim);
}

/* ---------- 闪卡选择 ---------- */

.picker {
  display: flex;
  flex-direction: column;
  gap: 4px;
}

.pick {
  display: flex;
  align-items: center;
  gap: 10px;
  padding: 8px 10px;
  border-radius: var(--r-md);
  border: 1px solid transparent;
  text-align: left;
  cursor: pointer;
  transition:
    border-color var(--dur-fast),
    background-color var(--dur-fast);
}

.pick.on {
  border-color: var(--line-strong);
  background: var(--glass-float);
}

@media (hover: hover) and (pointer: fine) {
  .pick:hover {
    background: var(--glass-float);
  }
}

.pick-no {
  flex: none;
  font-size: 10px;
  letter-spacing: 0.08em;
  color: var(--ink-faint);
}

.pick.on .pick-no {
  color: var(--ink);
}

.pick-main {
  flex: 1;
  min-width: 0;
  display: flex;
  flex-direction: column;
  gap: 1px;
}

.pick-main b {
  font-size: 13.5px;
  font-weight: 700;
  letter-spacing: 0.01em;
  white-space: nowrap;
}

.pick-main small {
  font-size: 11px;
  color: var(--ink-dim);
  white-space: nowrap;
  overflow: hidden;
  text-overflow: ellipsis;
}

.pick-arrow {
  flex: none;
  color: var(--ink-faint);
  opacity: 0;
  transform: translateX(-4px);
  transition:
    opacity var(--dur-fast),
    transform var(--dur-fast),
    color var(--dur-fast);
}

.pick.on .pick-arrow {
  opacity: 1;
  transform: none;
  color: var(--ink);
}

@media (hover: hover) and (pointer: fine) {
  .pick:hover .pick-arrow {
    opacity: 1;
    transform: none;
  }
}

.side-hint {
  display: flex;
  align-items: center;
  gap: 8px;
  font-size: 11px;
  color: var(--ink-faint);
  white-space: nowrap;
}

.keys {
  display: inline-flex;
  gap: 3px;
}

.keys kbd {
  display: inline-grid;
  place-items: center;
  min-width: 20px;
  height: 20px;
  padding: 0 5px;
  border-radius: 5px;
  border: 1px solid var(--line);
  font-family: var(--font-mono);
  font-size: 10px;
  color: var(--ink-dim);
}

/* ---------- 牌组 ---------- */

.deck {
  display: flex;
  flex-direction: column;
  align-items: center;
  gap: 10px;
  min-width: 0;
}

.deck-stage {
  position: relative;
  width: min(100%, 620px, calc((100svh - 310px) * 1.426));
  aspect-ratio: 16 / 11.22;
  flex: none;
}

.flashcard-frame {
  position: absolute;
  inset: 0;
  z-index: 0;
  opacity: 0;
  pointer-events: none;
  transform: translate3d(0, 0, 0) scale(0.92);
  transition:
    transform 0.6s var(--ease-out),
    opacity 0.45s var(--ease-out);
  perspective: 1800px;
}

.flashcard-frame.is-next {
  z-index: 1;
  opacity: 0.9;
  transform: translate3d(3.2%, -3.2%, 0) scale(0.955) rotate(1.7deg);
  pointer-events: auto;
  cursor: pointer;
}

.flashcard-frame.is-prev {
  z-index: 1;
  opacity: 0.82;
  transform: translate3d(-3.2%, -3.2%, 0) scale(0.955) rotate(-1.7deg);
  pointer-events: auto;
  cursor: pointer;
}

.flashcard-frame.is-active {
  z-index: 2;
  opacity: 1;
  transform: none;
  pointer-events: auto;
}

.flashcard-frame:not(.is-active) iframe {
  pointer-events: none;
}

/* 叠在后面的闪卡只露出干净的卡面轮廓，不显示被裁切的文字与画面 */
.flashcard-frame:not(.is-active) .face > * {
  visibility: hidden;
}

.tilt {
  position: absolute;
  inset: 0;
  transform-style: preserve-3d;
  transition: transform 0.18s ease-out;
}

.flashcard-frame.is-active .tilt {
  transform: rotateX(var(--rx, 0deg)) rotateY(var(--ry, 0deg));
}

.flipper {
  position: absolute;
  inset: 0;
  transform-style: preserve-3d;
  transition: transform 0.72s cubic-bezier(0.2, 0.8, 0.2, 1);
}

.flashcard-frame.is-back .flipper {
  transform: rotateY(180deg);
}

.face {
  position: absolute;
  inset: 0;
  display: flex;
  flex-direction: column;
  overflow: hidden;
  border-radius: 16px;
  border: 1px solid var(--card-edge);
  background: var(--card-face);
  opacity: 1;
  backface-visibility: hidden;
  -webkit-backface-visibility: hidden;
  /* 翻面时两面在 90° 侧立处交叉显隐：先等 .26s，再用 .14s 完成淡入 / 淡出 */
  transition:
    border-color var(--dur-mid),
    opacity 0.14s linear 0.26s;
}

.flashcard-frame.is-active .face {
  border-color: var(--card-edge);
}

@media (hover: hover) and (pointer: fine) {
  .flashcard-frame.is-active:hover .face {
    border-color: var(--card-edge-hi);
  }
}

.face.back {
  transform: rotateY(180deg);
  opacity: 0;
  pointer-events: none;
}

.flashcard-frame.is-back .face.back {
  opacity: 1;
  pointer-events: auto;
}

.flashcard-frame.is-back .face.front {
  opacity: 0;
  pointer-events: none;
}

/* ---------- 卡面顶部 / 底部条 ---------- */

.bar {
  display: flex;
  align-items: center;
  gap: 10px;
  height: 46px;
  flex: none;
  padding: 0 10px 0 14px;
  background: var(--card-bar);
  border-bottom: 1px solid var(--line);
}

.bar.foot {
  height: 40px;
  padding: 0 14px;
  border-bottom: 0;
  border-top: 1px solid var(--line);
}

.bar-no {
  flex: none;
  font-size: 10.5px;
  letter-spacing: 0.1em;
  color: var(--ink-faint);
}

.bar-title {
  font-size: 14px;
  font-weight: 700;
  letter-spacing: 0.02em;
  white-space: nowrap;
}

.bar-tag {
  font-size: 10.5px;
  padding: 2px 8px;
  border-radius: var(--r-pill);
  border: 1px solid var(--line);
  color: var(--ink-dim);
  white-space: nowrap;
}

.bar-spacer {
  flex: 1;
  min-width: 0;
}

.bar-btn {
  display: inline-flex;
  align-items: center;
  justify-content: center;
  gap: 5px;
  flex: none;
  height: 28px;
  padding: 0 11px;
  border-radius: var(--r-pill);
  border: 1px solid var(--line);
  font-size: 11.5px;
  font-weight: 500;
  color: var(--ink);
  white-space: nowrap;
  cursor: pointer;
  transition:
    background-color var(--dur-fast),
    border-color var(--dur-fast),
    color var(--dur-fast);
}

.bar-btn.icon {
  width: 28px;
  padding: 0;
}

@media (hover: hover) and (pointer: fine) {
  .bar-btn:hover {
    background: var(--accent);
    border-color: transparent;
    color: var(--accent-ink);
  }
}

.bar-btn kbd {
  font-family: var(--font-mono);
  font-size: 9.5px;
  opacity: 0.7;
}

/* ---------- 正面：实时模板视口 ---------- */

.view {
  position: relative;
  flex: 1;
  min-height: 0;
  background: #101014;
}

.view-frame {
  position: absolute;
  inset: 0;
  display: block;
  width: 100%;
  height: 100%;
  border: 0;
  background: #101014;
}

.view-loading {
  position: absolute;
  inset: 0;
  display: flex;
  align-items: center;
  justify-content: center;
  gap: 9px;
  font-size: 12px;
  letter-spacing: 0.1em;
  color: rgba(255, 255, 255, 0.72);
  background: #101014;
}

.loading-dot {
  width: 6px;
  height: 6px;
  border-radius: 50%;
  background: #ffffff;
  animation: loading-pulse 1.2s ease-in-out infinite;
}

@keyframes loading-pulse {
  0%,
  100% {
    opacity: 0.25;
    transform: scale(0.8);
  }
  50% {
    opacity: 1;
    transform: scale(1);
  }
}

.view-pill {
  position: absolute;
  left: 10px;
  bottom: 10px;
  padding: 4px 10px;
  border-radius: var(--r-pill);
  font-size: 10.5px;
  letter-spacing: 0.06em;
  color: rgba(255, 255, 255, 0.88);
  background: rgba(16, 16, 20, 0.6);
  border: 1px solid rgba(255, 255, 255, 0.24);
  backdrop-filter: blur(8px);
  -webkit-backdrop-filter: blur(8px);
  pointer-events: none;
  white-space: nowrap;
}

.foot-item {
  display: inline-flex;
  align-items: center;
  gap: 6px;
  min-width: 0;
  font-size: 11px;
  color: var(--ink-soft);
  white-space: nowrap;
  overflow: hidden;
  text-overflow: ellipsis;
}

.foot-item i {
  font-style: normal;
  font-size: 10px;
  letter-spacing: 0.12em;
  color: var(--ink-faint);
}

.foot-hint {
  flex: none;
  font-size: 10.5px;
  color: var(--ink-faint);
  white-space: nowrap;
}

/* ---------- 背面：概念白板 ---------- */

.board-wrap {
  position: relative;
  flex: 1;
  min-height: 0;
  container-type: size;
}

.board {
  position: absolute;
  inset: 0;
  display: flex;
  flex-direction: column;
  gap: clamp(8px, 2.6cqh, 16px);
  padding: clamp(9px, 4.4cqh, 18px) clamp(10px, 2.8cqw, 18px) clamp(8px, 3.8cqh, 14px);
  overflow: hidden;
  background-color: var(--board-paper);
  background-image: radial-gradient(var(--board-dot) 1px, transparent 1.3px);
  background-size: 14px 14px;
}

.board-top {
  display: grid;
  grid-template-columns: minmax(0, 0.9fr) auto minmax(0, 1.1fr);
  align-items: stretch;
  gap: clamp(6px, 1.4cqw, 12px);
  min-height: 0;
}

.note {
  display: flex;
  flex-direction: column;
  gap: clamp(4px, 1.4cqh, 8px);
  min-width: 0;
  padding: clamp(8px, 2.8cqh, 13px) clamp(9px, 1.9cqw, 14px);
  border-radius: 9px;
  border: 1px solid var(--line);
  background: var(--board-sticky);
}

.concept-note {
  transform: rotate(-1.1deg);
}

.node-note {
  transform: rotate(0.7deg);
}

.note-k {
  font-family: var(--font-mono);
  font-size: clamp(8.5px, 1.55cqw, 10px);
  letter-spacing: 0.14em;
  color: var(--ink-faint);
  white-space: nowrap;
}

.concept-note .note-v {
  font-size: clamp(12px, 2.35cqw, 16.5px);
  font-weight: 700;
  line-height: 1.5;
  letter-spacing: 0.005em;
}

.note-sub {
  margin-top: auto;
  font-size: clamp(9px, 1.6cqw, 10.5px);
  color: var(--ink-faint);
}

.node-list {
  display: flex;
  flex-wrap: wrap;
  align-content: flex-start;
  gap: clamp(4px, 1cqh, 7px) clamp(4px, 0.9cqw, 7px);
}

.node-list li {
  display: inline-flex;
  align-items: center;
  gap: 5px;
  padding: clamp(2px, 0.9cqh, 4px) clamp(6px, 1.2cqw, 10px);
  border-radius: 6px;
  border: 1px solid var(--line);
  background: var(--card-face);
  font-size: clamp(9.5px, 1.75cqw, 12px);
  line-height: 1.35;
  color: var(--ink-soft);
  white-space: nowrap;
  transform: rotate(calc((var(--n) - 2.5) * 0.45deg));
}

.node-list li::before {
  content: "";
  width: 4px;
  height: 4px;
  border-radius: 50%;
  background: var(--ink-dim);
  flex: none;
}

.flashcard-frame.is-back .node-list li {
  animation: node-in 0.46s var(--ease-spring) both;
  animation-delay: calc(240ms + var(--n) * 55ms);
}

@keyframes node-in {
  from {
    opacity: 0;
    transform: translateY(6px) scale(0.86) rotate(calc((var(--n) - 2.5) * 0.45deg));
  }
}

.board-link {
  display: flex;
  flex-direction: column;
  align-items: center;
  justify-content: center;
  gap: 5px;
  font-family: var(--font-mono);
  font-size: 9px;
  letter-spacing: 0.1em;
  color: var(--ink-dim);
}

.link-tag {
  padding: 2px 6px;
  border-radius: var(--r-pill);
  border: 1px solid var(--line-strong);
  color: var(--ink);
  font-size: 9px;
}

.link-line {
  position: relative;
  width: clamp(20px, 3.4cqw, 40px);
  height: 1px;
  background: var(--line-strong);
}

.link-line::after {
  content: "";
  position: absolute;
  right: 0;
  top: -3px;
  width: 6px;
  height: 6px;
  border-top: 1px solid var(--line-strong);
  border-right: 1px solid var(--line-strong);
  transform: rotate(45deg);
}

.link-sub {
  font-family: var(--font-sans);
  font-size: 8.5px;
  letter-spacing: 0.08em;
  color: var(--ink-faint);
  white-space: nowrap;
}

.board-flow {
  display: flex;
  align-items: center;
  gap: 10px;
  flex: none;
  margin: auto 0;
}

.flow-dash {
  flex: 1;
  height: 1px;
  background: repeating-linear-gradient(90deg, var(--line-strong) 0 5px, transparent 5px 10px);
}

.flow-cap {
  font-family: var(--font-mono);
  font-size: clamp(8.5px, 1.5cqw, 10px);
  letter-spacing: 0.16em;
  color: var(--ink-faint);
  white-space: nowrap;
}

.board-bottom {
  display: flex;
  flex-direction: column;
  gap: clamp(6px, 1.8cqh, 10px);
  padding-top: clamp(7px, 2.2cqh, 12px);
  border-top: 1px dashed var(--line);
  flex: none;
}

.recipe {
  display: grid;
  grid-template-columns: repeat(3, minmax(0, 1fr));
  gap: clamp(5px, 1.2cqw, 9px);
}

.recipe-row {
  display: flex;
  flex-direction: column;
  gap: 2px;
  min-width: 0;
  padding: clamp(5px, 1.8cqh, 8px) clamp(6px, 1.3cqw, 10px);
  border: 1px solid var(--line);
  border-radius: 8px;
  background: var(--board-sticky);
}

.recipe-k {
  font-family: var(--font-mono);
  font-size: clamp(8px, 1.4cqw, 9.5px);
  letter-spacing: 0.14em;
  color: var(--ink-faint);
  white-space: nowrap;
}

.recipe-v {
  font-size: clamp(9.5px, 1.7cqw, 12px);
  font-weight: 600;
  line-height: 1.35;
  color: var(--ink-soft);
}

.recipe-v.mono {
  font-weight: 500;
  letter-spacing: 0;
  overflow-wrap: anywhere;
}

.board-tip {
  font-size: clamp(9.5px, 1.65cqw, 11.5px);
  line-height: 1.55;
  color: var(--ink-dim);
}

/* 卡片较矮 / 较窄时的白板紧凑排版（容器查询：以白板自身尺寸为准） */
@container (max-height: 258px) {
  .board {
    gap: 8px;
    padding: 10px 12px;
  }
  .note {
    padding: 8px 10px;
    gap: 4px;
  }
  .note-sub {
    display: none;
  }
  .board-tip,
  .board-flow {
    display: none;
  }
  .board-bottom {
    padding-top: 7px;
    gap: 6px;
    margin-top: auto;
  }
}

@container (max-width: 450px) {
  .board-top {
    grid-template-columns: minmax(0, 0.82fr) minmax(0, 1.18fr);
  }
  .board-link {
    display: none;
  }
  .board-tip,
  .board-flow {
    display: none;
  }
  .recipe {
    grid-template-columns: repeat(2, minmax(0, 1fr));
  }
  .recipe-skills {
    grid-column: 1 / -1;
    flex-direction: row;
    align-items: baseline;
    gap: 6px;
  }
}

/* ---------- 牌组底栏 ---------- */

.deck-foot {
  display: flex;
  align-items: center;
  gap: 12px;
  width: min(100%, 620px, calc((100svh - 310px) * 1.426));
  padding: 0 4px;
}

.deck-dots {
  display: flex;
  align-items: center;
  gap: 6px;
}

.dot-btn {
  width: 6px;
  height: 6px;
  border-radius: var(--r-pill);
  background: var(--line-strong);
  cursor: pointer;
  transition:
    width var(--dur-mid) var(--ease-out),
    background-color var(--dur-mid);
}

.dot-btn.on {
  width: 20px;
  background: var(--ink);
}

.deck-count {
  font-size: 10.5px;
  letter-spacing: 0.1em;
  color: var(--ink-faint);
}

.deck-spacer {
  flex: 1;
}

.deck-arrows {
  display: flex;
  gap: 6px;
}

.arrow-btn {
  display: grid;
  place-items: center;
  width: 30px;
  height: 30px;
  border-radius: 50%;
  border: 1px solid var(--line);
  color: var(--ink);
  cursor: pointer;
  transition:
    background-color var(--dur-fast),
    border-color var(--dur-fast),
    color var(--dur-fast);
}

@media (hover: hover) and (pointer: fine) {
  .arrow-btn:hover {
    background: var(--accent);
    border-color: transparent;
    color: var(--accent-ink);
  }
}

/* ---------- 放大体验 ---------- */

.expand {
  position: fixed;
  inset: 0;
  z-index: 90;
  display: grid;
  place-items: center;
  padding: clamp(12px, 3vw, 36px);
  background: color-mix(in srgb, var(--bg) 80%, transparent);
  backdrop-filter: blur(18px) saturate(140%);
  -webkit-backdrop-filter: blur(18px) saturate(140%);
}

.expand-card {
  display: flex;
  flex-direction: column;
  width: min(1180px, 100%);
  max-height: 100%;
  aspect-ratio: 16 / 10.2;
  border-radius: var(--r-card);
  border: 1px solid var(--card-edge-hi);
  background: var(--card-face);
  overflow: hidden;
}

.expand-bar {
  display: flex;
  align-items: center;
  gap: 10px;
  height: 50px;
  flex: none;
  padding: 0 12px 0 16px;
  background: var(--card-bar);
  border-bottom: 1px solid var(--line);
}

.expand-title {
  font-size: 15px;
  font-weight: 700;
  letter-spacing: 0.02em;
  white-space: nowrap;
}

.expand-view {
  position: relative;
  flex: 1;
  min-height: 0;
  background: #101014;
}

.expand-foot {
  display: flex;
  align-items: center;
  justify-content: space-between;
  gap: 12px;
  height: 40px;
  flex: none;
  padding: 0 16px;
  background: var(--card-bar);
  border-top: 1px solid var(--line);
  overflow: hidden;
}

.expand-meta {
  display: inline-flex;
  align-items: center;
  gap: 6px;
  min-width: 0;
  font-size: 11.5px;
  color: var(--ink-soft);
  white-space: nowrap;
  overflow: hidden;
  text-overflow: ellipsis;
}

.expand-meta i {
  font-style: normal;
  font-size: 10px;
  letter-spacing: 0.12em;
  color: var(--ink-faint);
}

.expand-enter-active,
.expand-leave-active {
  transition: opacity var(--dur-mid) var(--ease-out);
}

.expand-enter-active .expand-card,
.expand-leave-active .expand-card {
  transition: transform var(--dur-mid) var(--ease-out);
}

.expand-enter-from,
.expand-leave-to {
  opacity: 0;
}

.expand-enter-from .expand-card,
.expand-leave-to .expand-card {
  transform: scale(0.96) translateY(8px);
}

/* ---------- 响应式 ---------- */

@media (max-width: 980px) {
  .cards-body {
    grid-template-columns: minmax(0, 1fr);
    gap: 18px;
  }
  .cards-side {
    order: 2;
  }
  .deck {
    order: 1;
  }
  .cards-body {
    align-items: stretch;
  }
  .flow {
    display: grid;
    grid-template-columns: repeat(3, minmax(0, 1fr));
    gap: 8px;
    border-top: 0;
  }
  .flow-item {
    border-bottom: 0;
  }
  .flow-step {
    flex-direction: column;
    gap: 7px;
    height: 100%;
    padding: 10px;
    border: 1px solid var(--line);
    border-radius: var(--r-md);
    background: var(--glass-float);
  }
  .flow-step.on {
    border-color: var(--line-strong);
  }
  .pick {
    padding: 7px 9px;
  }
}

@media (max-width: 760px) {
  .cards-head {
    flex-direction: column;
    align-items: flex-start;
    gap: 6px;
  }
  .cards-sub {
    text-align: left;
    padding-bottom: 0;
    font-size: 12.5px;
  }
  .deck-stage,
  .deck-foot {
    width: min(100%, 640px);
  }
  .deck-stage {
    aspect-ratio: 16 / 13;
  }
}

@media (max-width: 560px) {
  .flow {
    grid-template-columns: 1fr;
  }
  .flow-step {
    flex-direction: row;
    align-items: flex-start;
    gap: 10px;
  }
  .foot-item + .foot-item,
  .foot-hint {
    display: none;
  }
  .bar {
    gap: 8px;
    padding: 0 8px 0 12px;
  }
  .bar-tag {
    display: none;
  }
  .expand-foot .foot-hint {
    display: none;
  }
}

@media (max-height: 640px) and (min-width: 981px) {
  .cards-sub {
    display: none;
  }
}

/* 触屏 / 窄屏：放大层背板与浮标不做毛玻璃采样（整屏 blur 在手机上非常重） */
@media (max-width: 768px), (pointer: coarse) {
  .expand {
    backdrop-filter: none;
    -webkit-backdrop-filter: none;
    background: color-mix(in srgb, var(--bg) 95%, transparent);
  }
  .view-pill {
    backdrop-filter: none;
    -webkit-backdrop-filter: none;
    background: rgba(16, 16, 20, 0.78);
  }
}
</style>