import { computed, onBeforeUnmount, onMounted, ref, useTemplateRef, watch, type ShallowRef, type Ref } from 'vue'

const clamp = (v: number, min: number, max: number) => Math.min(max, Math.max(min, v))
const easeInOutQuart = (t: number) => (t < 0.5 ? 8 * t * t * t * t : 1 - Math.pow(-2 * t + 2, 4) / 2)

export interface DiveControls {
  /** 绑定到模板中 ref="trackEl" 的 .track 元素 */
  trackRef: Readonly<ShallowRef<HTMLElement | null>>
  /** 连续滚动进度 0 … count-1（可为小数） */
  progress: Ref<number>
  /** 当前吸附到的场景索引 */
  activeIndex: Ref<number>
  go: (index: number) => void
  next: () => void
  prev: () => void
}

/**
 * 深潜场景机：原生滚动 + sticky 舞台。
 *
 * 空间模型 —— 「潜入下一层」而不是平移：
 * - 每层场景是悬在纵向海沟里的一块「平台」，镜头沿 Z 轴向下潜入
 * - 即将进入的场景（local ≥ 0）从很深的 Z 处、以俯视倾角（rotateX +）和
 *   偏航 / 滚转（rotateY / rotateZ）从下方翻卷立起，由模糊变清晰
 * - 已经越过的场景（local < 0）被镜头穿过，向身后深处的 Z 急速退去、俯仰翻转、散入虚焦
 * - 切换途中给整个舞台一个交替方向的「镜头侧倾」（--dive-roll），
 *   像镜头在每一层之间转弯，每到一层回正
 * - 每个场景写入 --local，供场景内部前后景做纵深层次
 * - 写入全局 --p（0→1）驱动背景深度色相旅程
 */
export function useDive(count: number, keys?: string[]): DiveControls {
  const trackRef = useTemplateRef<HTMLElement>('trackEl')
  const progress = ref(0)
  const activeIndex = computed(() => clamp(Math.round(progress.value), 0, Math.max(0, count - 1)))

  let raf = 0
  let resizeTimer = 0
  let reduceMotion = false
  let media: MediaQueryList | null = null
  /* 触屏 / 窄屏：省掉整屏 filter: blur() 的逐帧重绘，只保留 transform + opacity 过渡，避免移动端滚动卡顿 */
  let lightFx = false
  let fxMedia: MediaQueryList | null = null
  let sceneEls: HTMLElement[] = []
  let anchorEls: HTMLElement[] = []

  function refreshScenes() {
    const stage = trackRef.value?.querySelector<HTMLElement>('.stage-inner')
    sceneEls = stage ? Array.from(stage.querySelectorAll<HTMLElement>(':scope > .scene')) : []
    anchorEls = trackRef.value
      ? Array.from(trackRef.value.querySelectorAll<HTMLElement>('.snap-anchor'))
      : []
  }

  /* 场景高度以吸附锚点的实际布局高度（100svh）为准，而不是 window.innerHeight：
   * 手机浏览器地址栏伸缩会改变 innerHeight（lvh ↔ svh），用 innerHeight 会导致切换落位后
   * 场景停在非零 local 上（看起来放大/缩小、倾斜），随后又被 resize 校正反复跳动。 */
  function stepHeight() {
    const a = anchorEls[0]
    return (a && a.offsetHeight) || window.innerHeight || 1
  }

  function anchorTop(i: number) {
    const idx = clamp(i, 0, Math.max(0, anchorEls.length - 1))
    const a = anchorEls[idx]
    return a ? a.getBoundingClientRect().top + window.scrollY : idx * stepHeight()
  }

  /* 镜头下潜动画（自定义缓动滚动，期间暂停 scroll-snap 以便逐帧呈现 3D 过渡） */
  let animRaf = 0

  /* 滚轮手势机：一次滚动手势（滚轮一格 / 触控板一次滑动）只下潜或上浮一个场景 */
  let wheelAcc = 0
  let lastWheelTime = 0
  let wheelGestureUsed = false
  let busyUntil = 0

  const vh = () => stepHeight()

  function apply() {
    raf = 0
    const stage = trackRef.value?.querySelector<HTMLElement>('.stage-inner')
    if (!stage) return

    const p = clamp(window.scrollY / vh(), 0, count - 1)
    progress.value = p
    const root = document.documentElement.style
    root.setProperty('--p', (count > 1 ? p / (count - 1) : 0).toFixed(4))

    /* 镜头侧倾：场景静止时为 0，切换途中达到峰值，且每一层交替方向（转弯感） */
    const roll = reduceMotion ? 0 : Math.sin(Math.PI * p) * 1.7
    root.setProperty('--dive-roll', `${roll.toFixed(3)}deg`)

    const vhPx = vh()
    if (sceneEls.length !== count || anchorEls.length !== count) refreshScenes()
    sceneEls.forEach((el, i) => {
      const local = p - i
      const abs = Math.abs(local)

      if (abs > 0.94) {
        el.style.visibility = 'hidden'
        el.style.pointerEvents = 'none'
        return
      }
      el.style.visibility = 'visible'
      el.style.pointerEvents = abs < 0.3 ? 'auto' : 'none'
      el.style.zIndex = String(120 - Math.round(abs * 60))
      el.style.setProperty('--local', local.toFixed(4))

      if (reduceMotion) {
        el.style.transform = 'none'
        el.style.opacity = abs < 0.5 ? '1' : '0'
        el.style.filter = 'none'
        return
      }

      let tz: number
      let ty: number
      let rx: number
      let ry: number
      let rz: number
      let opacity: number
      let blur: number

      if (local >= 0) {
        // 尚未抵达（更深一层）：从海沟深处被「吸入」，俯视倾角翻卷立起
        const k = local
        tz = -1750 * k
        ty = vhPx * 0.46 * k
        rx = 58 * k
        ry = -17 * k
        rz = 5.5 * k
        opacity = clamp(1 - k / 0.78, 0, 1)
        blur = 15 * k
      } else {
        // 已经越过（镜头潜得更深）：上层平台向身后深处坠去、翻转、虚焦
        const t = -local
        tz = -1350 * t
        ty = -vhPx * 0.42 * t
        rx = -72 * t
        ry = 15 * t
        rz = -7 * t
        opacity = clamp(1 - t / 0.7, 0, 1)
        blur = 13 * t
      }

      el.style.transform =
        `translate3d(0, ${ty.toFixed(2)}px, ${tz.toFixed(2)}px) ` +
        `rotateX(${rx.toFixed(2)}deg) rotateY(${ry.toFixed(2)}deg) rotateZ(${rz.toFixed(2)}deg)`
      el.style.opacity = opacity.toFixed(3)
      el.style.filter = !lightFx && blur > 0.05 ? `blur(${blur.toFixed(2)}px)` : 'none'
    })
  }

  function schedule() {
    if (!raf) raf = requestAnimationFrame(apply)
  }

  function cancelDive() {
    if (animRaf) cancelAnimationFrame(animRaf)
    animRaf = 0
    document.documentElement.classList.remove('is-diving')
  }

  function go(index: number) {
    const target = clamp(Math.round(index), 0, count - 1)
    if (anchorEls.length !== count) refreshScenes()
    const to = anchorTop(target)
    const from = window.scrollY
    cancelDive()

    if (reduceMotion || Math.abs(to - from) < 2) {
      busyUntil = performance.now() + 420
      window.scrollTo({ top: to, behavior: reduceMotion ? 'auto' : 'smooth' })
      return
    }

    // 一次完整下潜约 0.95s，缓入缓出：前段蓄势、中段穿过、后段稳稳落在下一层
    const dur = 950
    const t0 = performance.now()
    busyUntil = t0 + dur
    document.documentElement.classList.add('is-diving')

    const step = () => {
      const t = Math.min(1, (performance.now() - t0) / dur)
      window.scrollTo({ top: from + (to - from) * easeInOutQuart(t), behavior: 'auto' })
      if (t < 1) {
        animRaf = requestAnimationFrame(step)
      } else {
        animRaf = 0
        window.scrollTo({ top: to, behavior: 'auto' })
        document.documentElement.classList.remove('is-diving')
      }
    }
    animRaf = requestAnimationFrame(step)
  }

  const next = () => go(activeIndex.value + 1)
  const prev = () => go(activeIndex.value - 1)

  function onScroll() {
    schedule()
  }

  function onWheel(e: WheelEvent) {
    if (e.ctrlKey) return
    // 局部滚动容器（矮屏下的产品矩阵）优先自己滚动，到边界再交还场景切换
    const target = e.target as HTMLElement | null
    const scroller = target?.closest<HTMLElement>('[data-scrollable]')
    if (scroller && scroller.scrollHeight > scroller.clientHeight + 2) {
      const atTop = scroller.scrollTop <= 0
      const atBottom = scroller.scrollTop + scroller.clientHeight >= scroller.scrollHeight - 2
      if (e.deltaY > 0 && !atBottom) return
      if (e.deltaY < 0 && !atTop) return
    }

    const unit = e.deltaMode === 1 ? 32 : e.deltaMode === 2 ? vh() : 1
    const delta = e.deltaY * unit
    if (delta === 0) return
    e.preventDefault()

    const now = performance.now()
    // 与上一次滚轮事件间隔超过 160ms 视为一次新手势
    if (now - lastWheelTime > 160) {
      wheelAcc = 0
      wheelGestureUsed = false
    }
    lastWheelTime = now
    if (wheelGestureUsed) return // 同一手势的惯性余量：吸收掉，不连续跳场景
    wheelAcc += delta
    if (Math.abs(wheelAcc) < 30) return
    wheelGestureUsed = true
    if (now < busyUntil) return // 上一次下潜尚未结束
    go(activeIndex.value + Math.sign(wheelAcc))
  }

  /** 触摸拖动 / 手动滚动时立即让出控制权 */
  function onTouchStart() {
    cancelDive()
  }

  function onResize() {
    schedule()
    window.clearTimeout(resizeTimer)
    resizeTimer = window.setTimeout(() => {
      // 下潜动画进行中（如手机地址栏伸缩触发的 resize）不打断动画，落位后自会对齐
      if (animRaf) return
      const p = window.scrollY / vh()
      const nearest = Math.round(p)
      if (Math.abs(p - nearest) > 0.02) window.scrollTo({ top: anchorTop(nearest), behavior: 'auto' })
      apply()
    }, 140)
  }

  function onKeydown(e: KeyboardEvent) {
    if (e.defaultPrevented || e.metaKey || e.ctrlKey || e.altKey) return
    const target = e.target as HTMLElement | null
    if (target) {
      const interactive = target.closest('button, a, input, textarea, select, [contenteditable]')
      // 焦点在交互元素上时，空格 / 回车交还给元素本身
      if (interactive && (e.key === ' ' || e.key === 'Enter')) return
      // 舞台内部出现局部滚动容器时，方向键优先滚动它
      const scroller = target.closest<HTMLElement>('[data-scrollable]')
      if (scroller && scroller.scrollHeight > scroller.clientHeight + 2) {
        const atTop = scroller.scrollTop <= 0
        const atBottom = scroller.scrollTop + scroller.clientHeight >= scroller.scrollHeight - 2
        if ((e.key === 'ArrowDown' || e.key === 'PageDown') && !atBottom) return
        if ((e.key === 'ArrowUp' || e.key === 'PageUp') && !atTop) return
      }
    }
    switch (e.key) {
      case 'ArrowDown':
      case 'PageDown':
        e.preventDefault()
        next()
        break
      case 'ArrowUp':
      case 'PageUp':
        e.preventDefault()
        prev()
        break
      case ' ':
        e.preventDefault()
        if (e.shiftKey) prev()
        else next()
        break
      case 'Home':
        e.preventDefault()
        go(0)
        break
      case 'End':
        e.preventDefault()
        go(count - 1)
        break
      default:
        break
    }
  }

  function onMediaChange(e: MediaQueryListEvent) {
    reduceMotion = e.matches
    apply()
  }

  function onFxChange(e: MediaQueryListEvent) {
    lightFx = e.matches
    apply()
  }

  function sceneIndexFromHash(): number {
    if (!keys) return 0
    const key = window.location.hash.replace(/^#\/?/, '')
    const idx = keys.indexOf(key)
    return idx >= 0 ? idx : 0
  }

  // 地址栏与当前场景同步（不产生历史堆栈）
  if (keys) {
    watch(activeIndex, (i) => {
      const key = keys[i]
      if (key && window.location.hash.replace(/^#\/?/, '') !== key) {
        window.history.replaceState(null, '', `#${key}`)
      }
    })
  }

  function onHashChange() {
    cancelDive()
    if (anchorEls.length !== count) refreshScenes()
    const idx = sceneIndexFromHash()
    window.scrollTo({ top: anchorTop(idx), behavior: 'auto' })
    apply()
  }

  onMounted(() => {
    media = window.matchMedia('(prefers-reduced-motion: reduce)')
    reduceMotion = media.matches
    media.addEventListener('change', onMediaChange)
    fxMedia = window.matchMedia('(max-width: 768px), (pointer: coarse)')
    lightFx = fxMedia.matches
    fxMedia.addEventListener('change', onFxChange)
    if (!lightFx) document.documentElement.classList.add('dive-blur-fx')
    window.addEventListener('scroll', onScroll, { passive: true })
    window.addEventListener('wheel', onWheel, { passive: false })
    window.addEventListener('touchstart', onTouchStart, { passive: true })
    window.addEventListener('resize', onResize)
    window.addEventListener('keydown', onKeydown)
    window.addEventListener('hashchange', onHashChange)
    refreshScenes()
    // 深链直达：首屏按 hash 定位到对应场景
    const start = sceneIndexFromHash()
    if (start > 0) window.scrollTo({ top: anchorTop(start), behavior: 'auto' })
    apply()
  })

  onBeforeUnmount(() => {
    if (raf) cancelAnimationFrame(raf)
    cancelDive()
    window.clearTimeout(resizeTimer)
    media?.removeEventListener('change', onMediaChange)
    fxMedia?.removeEventListener('change', onFxChange)
    document.documentElement.classList.remove('dive-blur-fx')
    window.removeEventListener('scroll', onScroll)
    window.removeEventListener('wheel', onWheel)
    window.removeEventListener('touchstart', onTouchStart)
    window.removeEventListener('resize', onResize)
    window.removeEventListener('keydown', onKeydown)
    window.removeEventListener('hashchange', onHashChange)
  })

  return { trackRef, progress, activeIndex, go, next, prev }
}