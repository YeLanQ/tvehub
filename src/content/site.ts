/**
 * L2 · 内容层 —— 站点级元信息（标题 / 描述 / 页脚）
 */

export interface SiteConfig {
  title: string
  description: string
  footer: { left: string; right: string }
}

export const site: SiteConfig = {
  title: '忆数创作台 · 产品发布站',
  description: '化繁为简，创意就在指尖。忆数创作台与忆数空间。',
  footer: { left: '© 2026 忆数团队', right: '化繁为简，创意就在指尖' },
}