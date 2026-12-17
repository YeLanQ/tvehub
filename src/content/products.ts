/**
 * L2 · 内容层 —— 产品矩阵
 * ------------------------------------------------------------
 * 每周更新产品形态只需要改这个文件（新增 / 删减 / 换入口 / 换下载链接）。
 * 产品矩阵、旗舰展台、快捷下载的产品名都从这里派生。
 *
 * 接入真实下载：把下载条目的 `href` 从 '#' 改为 CDN / Releases 地址
 * （http(s) 链接直接新标签页打开；'#' 弹出「链接待接入」占位提示）。
 * 应用市场入口：`store: true` 表示跳转应用市场页面，界面不展示为安装包下载。
 */

export type PlatformKey = 'windows' | 'android' | 'harmony' | 'linux' | 'web' | 'source'

export interface DownloadLink {
  platform: PlatformKey
  /** 按钮文案，如 Windows 版 / 安卓版 / 华为应用市场 */
  label: string
  /** 体积（仅直接下载展示） */
  size?: string
  /** 附加提示（如移动端推荐使用平板） */
  note?: string
  /** '#' 为占位；http(s) 链接直接跳转 */
  href: string
  /** 应用市场入口（如华为应用市场），不展示为安装包下载 */
  store?: boolean
}

export interface Product {
  id: string
  name: string
  /** 一句话定位标签，如「三维创作台」 */
  role: string
  /** 卡片单行简介（控制在一行内） */
  tagline: string
  /** 旗舰展台长描述（缺省回退 tagline） */
  summary?: string
  /** 旗舰展台特性芯片 */
  specs?: string[]
  /** 产品图形标识（ProductGlyph 内置：tvehub / memora 等） */
  glyph?: string
  /** 下载 / 获取入口 */
  downloads: DownloadLink[]
}

export const products: Product[] = [
  {
    id: 'tvehub',
    name: '忆数创作台',
    role: '三维创作台',
    tagline: '智能三维创作台，把灵感变成可交互的作品',
    summary: '忆数创作台是一款智能三维创作工具：场景、脚本与逻辑在同一处搭建，让想法更快成为可交互的作品。',
    specs: ['图形渲染双后端', '三套物理引擎', '智能场景与脚本', '所见即所得的三维工作台'],
    downloads: [
      {
        platform: 'windows',
        label: 'Windows 版',
        size: '54.6 MB',
        href: '#',
      },
      {
        platform: 'android',
        label: '安卓版',
        size: '83.1 MB',
        note: '推荐使用平板',
        href: '#',
      },
      {
        platform: 'harmony',
        label: '华为应用市场',
        note: '推荐使用平板',
        href: 'https://appgallery.huawei.com/',
        store: true,
      },
    ],
  },
  {
    id: 'memora',
    name: '忆数空间',
    role: '空间相册',
    tagline: '本地优先的空间媒体相册，离线沉浸播放',
    summary: '忆数空间是一款本地优先的空间媒体相册：把标准单页记忆页面与任意三维网页收进同一个相册，离线也能沉浸播放。',
    specs: ['多端同源架构', '离线沉浸播放', '标准单页记忆页面', '任意三维网页'],
    downloads: [
      {
        platform: 'windows',
        label: 'Windows 版',
        size: '6.5 MB',
        href: '#',
      },
      {
        platform: 'android',
        label: '安卓版',
        size: '3.1 MB',
        note: '推荐使用平板',
        href: '#',
      },
      {
        platform: 'harmony',
        label: '华为应用市场',
        note: '推荐使用平板',
        href: 'https://appgallery.huawei.com/',
        store: true,
      },
    ],
  },
]

/** 默认旗舰（产品矩阵第一款；蓝图里可用 showcase.productId 指定别的） */
export const flagship = products[0]

export function findProduct(id: string): Product | undefined {
  return products.find((p) => p.id === id)
}

export function productById(id: string): Product {
  const found = findProduct(id)
  if (!found) throw new Error(`Unknown product: ${id}`)
  return found
}

/** 首屏统计：由产品数据派生，增删产品自动跟随 */
export function productStats(list: Product[] = products) {
  return { count: list.length }
}