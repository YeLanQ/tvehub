/**
 * L3 · 蓝图层 —— 单页由哪些区块按什么顺序组成
 * ------------------------------------------------------------
 * 这是「单页 · 多层结构」的结构清单：
 *   - 增删 / 重排区块：改 sections 数组即可（顶部导航、滚动吸附、深链自动跟随）
 *   - 区块的文案与变体：改对应 spec.props，不需要动组件
 *   - scene 提供该节点的导航元信息（导航短名 / 完整名）
 *   - key 即深链锚点（#hero / #fleet / …），也是 CTA 的跳转目标
 */

export interface SceneMeta {
  /** 节点的完整名称 */
  name: string
  /** 顶部导航短名（缺省用 name） */
  navLabel?: string
}

export interface CtaSpec {
  label: string
  /** 目标区块的 key */
  target: string
  variant: 'primary' | 'ghost'
  icon?: 'down' | 'right' | 'up'
}

export interface HeroProps {
  eyebrow: string
  /** 标题第一行 */
  titleTop: string
  /** 标题第二行（主题强调） */
  titleMain: string
  titleDot?: string
  /** 导语，每项一行 */
  lead: string[]
  ctas: CtaSpec[]
}

export interface MatrixProps {
  eyebrow: string
  title: string
  subtitle: string
  /** 只展示指定产品 id；缺省展示 products 全部 */
  productIds?: string[]
  /** 卡片密度：standard（默认）/ compact（更紧凑，适合 ≥4 款产品） */
  density?: 'standard' | 'compact'
}

export interface ShowcaseProps {
  eyebrow: string
  /** 旗舰产品 id（来自 content/products.ts） */
  productId: string
  /** 覆盖产品 summary */
  description?: string
  /** 覆盖产品 specs */
  specs?: string[]
}

export interface FlashFlowStep {
  /** 步骤序号，如 01 */
  no: string
  /** 步骤标识：concept / board / card */
  key: string
  title: string
  /** 步骤标签，如 MCP / 引擎 × 插件 × 技能 */
  tag?: string
  desc: string
}

export interface FlashcardsProps {
  eyebrow: string
  titleLead: string
  /** 强调的标题片段 */
  titleAccent: string
  titleTail?: string
  subtitle: string
  /** 概念 → 白板 → 闪卡 三步流程 */
  flow: FlashFlowStep[]
  /** 只展示指定闪卡 id；缺省展示 content/flashcards.ts 全部 */
  cardIds?: string[]
}

export interface FinaleProps {
  eyebrow: string
  titleLead: string
  /** 强调的标题片段 */
  titleAccent: string
  titleTail: string
  subtitle: string
  /** 快捷下载的产品 id 列表；缺省 products 全部 */
  productIds?: string[]
  actions: CtaSpec[]
}

export interface SectionPropsMap {
  hero: HeroProps
  flashcards: FlashcardsProps
  matrix: MatrixProps
  showcase: ShowcaseProps
  finale: FinaleProps
}

export type SectionType = keyof SectionPropsMap

export type SectionSpec = {
  [K in SectionType]: { type: K; key: string; scene: SceneMeta; props: SectionPropsMap[K] }
}[SectionType]

export type SectionSpecOf<T extends SectionType> = Extract<SectionSpec, { type: T }>

/** 有序的区块清单：默认即四个页面节点 */
export const blueprint: SectionSpec[] = [
  {
    type: 'hero',
    key: 'hero',
    scene: { name: '概览', navLabel: '概览' },
    props: {
      eyebrow: '产品发布站',
      titleTop: '化繁为简，',
      titleMain: '创意就在指尖',
      titleDot: '。',
      lead: [
        '忆数创作台，把复杂的创作过程收进一个入口。',
        '忆数空间，把值得记住的时刻留在眼前。',
      ],
      ctas: [
        { label: '查看产品矩阵', target: 'fleet', variant: 'primary', icon: 'down' },
        { label: '直达下载', target: 'finale', variant: 'ghost', icon: 'right' },
      ],
    },
  },
  {
    type: 'flashcards',
    key: 'flash',
    scene: { name: '闪卡时代', navLabel: '闪卡' },
    props: {
      eyebrow: '闪卡时代',
      titleLead: '把复杂，',
      titleAccent: '折成一张闪卡',
      titleTail: '。',
      subtitle: 'MCP 把概念铺成白板，引擎和可复用的插件、技能，再把白板做成会互动的闪卡。',
      flow: [
        { no: '01', key: 'concept', title: '概念', tag: '一句话', desc: '写下一个想表达的念头' },
        { no: '02', key: 'board', title: '白板', tag: 'MCP', desc: 'MCP 把概念展开成节点、层级与关系' },
        { no: '03', key: 'card', title: '闪卡', tag: '引擎 × 插件 × 技能', desc: '引擎与可复用的插件、技能，把白板做成可交互闪卡' },
      ],
    },
  },
  {
    type: 'matrix',
    key: 'fleet',
    scene: { name: '产品矩阵', navLabel: '产品' },
    props: {
      eyebrow: '两款应用',
      title: '产品矩阵',
      subtitle: '两款应用，两种创作方式。选一件顺手的，即刻开始。',
    },
  },
  {
    type: 'showcase',
    key: 'flagship',
    scene: { name: '旗舰', navLabel: '旗舰' },
    props: {
      eyebrow: '旗舰产品',
      productId: 'tvehub',
    },
  },
  {
    type: 'finale',
    key: 'finale',
    scene: { name: '下载', navLabel: '下载' },
    props: {
      eyebrow: '开始使用',
      titleLead: '创作不必复杂，',
      titleAccent: '现在就开始',
      titleTail: '。',
      subtitle: '两款应用，两种创作方式。选一件顺手的，把想法变成作品。',
      actions: [
        { label: '回到顶部', target: 'hero', variant: 'primary', icon: 'up' },
        { label: '再看一遍产品矩阵', target: 'fleet', variant: 'ghost' },
      ],
    },
  },
]

export interface SceneListItem extends SceneMeta {
  key: string
}

/** 供导航组件使用的节点列表（从蓝图派生） */
export const scenes: SceneListItem[] = blueprint.map((s) => ({ key: s.key, ...s.scene }))