import { ref } from 'vue'
import type { DownloadLink, Product } from '../content/products'

/** 全局下载提示（由 App 渲染） */
export const toastMessage = ref('')

let timer = 0

/**
 * 统一下载点击处理：
 * - href 为 '#'（占位）：阻止跳转并提示链接待接入
 * - href 为 http(s)：交给浏览器新标签页打开（应用市场入口同样直接跳转）
 */
export function handleDownload(e: MouseEvent, product: Product, link: DownloadLink) {
  if (link.href === '#') {
    e.preventDefault()
    toastMessage.value = `「${product.name} · ${link.label}」下载链接待接入`
    window.clearTimeout(timer)
    timer = window.setTimeout(() => {
      toastMessage.value = ''
    }, 2800)
  }
}