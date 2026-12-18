/**
 * L2 · 内容层 —— 闪卡时代
 * ------------------------------------------------------------
 * 每张闪卡 = 一句概念 + 一块由 MCP 展开的概念白板 + 引擎/插件/技能做成的互动模板。
 * 新增一张闪卡：在 templates/ 放入 TVE 单页产物，然后在这里追加一条记录即可。
 * template 为相对站点根目录的路径（构建时由 vite.config.ts 的 templates 插件复制到 dist/templates）。
 */

export interface FlashcardRecipe {
  /** 引擎能力：相机 / 合成方式等 */
  engine: string
  /** 可复用插件：挂在「闪卡公告板」上的脚本组件所属插件 */
  plugin: string
  /** 可复用技能：插件暴露出的能力 */
  skills: string[]
  /** 交互说明（闪卡背面白板底部的一句提示） */
  interaction: string
}

export interface Flashcard {
  id: string
  title: string
  /** 卡片标签，如「贺岁 · 分层空间闪卡」 */
  tag: string
  /** 一句话概念（白板左侧便签） */
  concept: string
  /** TVE 单页模板相对路径 */
  template: string
  /** 模板正文里的白板节点（层级 / 卡壳部件） */
  nodes: string[]
  recipe: FlashcardRecipe
}

export const flashcards: Flashcard[] = [
  {
    id: 'sanyang',
    title: '三阳开泰',
    tag: '贺岁 · 分层空间闪卡',
    concept: '羊年海报加虹彩闪卡，拆成六层随指针错落。',
    template: 'templates/三阳开泰.html',
    nodes: ['背景', '红盘', '灯笼', '主羊', '梅花', '文字'],
    recipe: {
      engine: '正交相机 · 六层深度',
      plugin: 'holo-layer-card',
      skills: ['拆层脚本', 'HoloCard 着色器', '指针视差'],
      interaction: '移动指针：背景到文字六层按纵深错位，整张卡随视线倾斜；按下轻微回弹，松手回正。',
    },
  },
  {
    id: 'longteng',
    title: '龙腾云海',
    tag: '国风 · 鎏金卡壳',
    concept: '复用同一套插件，给祥龙穿云装进鎏金卡壳。',
    template: 'templates/龙腾云海.html',
    nodes: ['云海', '祥龙', '题印', '卡壳 · 底板', '卡壳 · 四沿', '卡壳 · 角件'],
    recipe: {
      engine: '正交相机 · 全息卡壳',
      plugin: 'holo-layer-card',
      skills: ['鎏金硬壳', '壳生成器', '指针视差'],
      interaction: '移动指针：云海、祥龙、题印在壳内分层错位，壳体随卡倾斜、按压回弹。',
    },
  },
]

export function findFlashcard(id: string): Flashcard | undefined {
  return flashcards.find((c) => c.id === id)
}