<script setup lang="ts">
/**
 * L5 · 装配壳
 * ------------------------------------------------------------
 * 只做四件事：把蓝图渲染成多层舞台 / 驱动下潜进度 /
 * 渲染极简 HUD 导航 / 渲染全局提示。
 * 不包含任何产品文案、颜色或区块结构 —— 那些分别在
 * content/*（L2-L3）与 design/*（L0-L1）。
 *
 * 空间分层（由下至上）：
 *   1. OceanBackdrop    纯色背景（跟随浏览器浅色 / 深色）
 *   2. .stage           内容层（浮动的极简面板 + 3D 透视下潜舞台）
 *   3. DepthHud         顶部悬浮导航
 *   4. .toast           全局提示
 */
import { computed, provide } from 'vue'
import OceanBackdrop from './system/backdrop/OceanBackdrop.vue'
import DepthHud from './system/ui/DepthHud.vue'
import { sectionRegistry } from './system/registry'
import { blueprint } from './content/blueprint'
import { useDive } from './composables/useDive'
import { toastMessage } from './composables/downloadToast'

const sections = blueprint
const count = sections.length
const sceneList = computed(() => sections.map((s) => ({ key: s.key, ...s.scene })))

const { activeIndex, go } = useDive(
  count,
  sections.map((s) => s.key),
)

/** 当前台前场景索引：供需要懒加载（如闪卡模板）或接管键盘的区块读取 */
provide('activeIndex', activeIndex)

/** 按区块 key 跳转（CTA / 区块内部按钮都只认 key，不认索引） */
function goKey(key: string) {
  const i = sections.findIndex((s) => s.key === key)
  if (i >= 0) go(i)
}
</script>

<template>
  <!-- 1 · 纯色背景层 -->
  <OceanBackdrop />

  <!-- 2 · HUD：一条极简顶部导航 -->
  <DepthHud :scenes="sceneList" :active-index="activeIndex" @go="go" />

  <!-- 3 · 内容层：由蓝图 × 注册表装配 -->
  <main ref="trackEl" class="track">
    <div class="stage">
      <div class="stage-inner">
        <div v-for="(spec, i) in sections" :key="spec.key" class="scene">
          <component :is="sectionRegistry[spec.type]" :spec="spec" :index="i" @navigate="goKey" />
        </div>
      </div>
    </div>

    <!-- 吸附锚点：每个下潜节点一屏 -->
    <div v-for="s in sections" :key="s.key" class="snap-anchor" aria-hidden="true"></div>
  </main>

  <!-- 4 · 全局提示 -->
  <Transition name="toast">
    <div v-if="toastMessage" class="toast" role="status" aria-live="polite">
      <span class="toast-dot"></span>{{ toastMessage }}
    </div>
  </Transition>
</template>