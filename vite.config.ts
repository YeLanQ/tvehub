import { copyFileSync, existsSync, mkdirSync, readdirSync, readFileSync } from 'node:fs'
import { fileURLToPath } from 'node:url'
import { resolve } from 'node:path'
import { defineConfig, type Plugin } from 'vite'
import vue from '@vitejs/plugin-vue'

const templatesRoot = fileURLToPath(new URL('./templates', import.meta.url))

/**
 * 闪卡模板：templates/ 下的 TVE 单页产物（自带运行时的独立 HTML）
 * - 开发：直接以原始 HTML 响应 /templates/*.html（不经过 Vite 的 HTML 注入）
 * - 构建：原样复制到 dist/templates/，与站点一起静态部署
 */
function templatesPlugin(): Plugin {
  return {
    name: 'tvehub-release:templates',
    configureServer(server) {
      server.middlewares.use((req, res, next) => {
        const url = decodeURIComponent((req.url || '').split('?')[0])
        if (!url.startsWith('/templates/') || !url.endsWith('.html')) return next()
        const name = url.slice('/templates/'.length)
        if (!name || name.includes('/') || name.includes('\\') || name.includes('..')) return next()
        const file = resolve(templatesRoot, name)
        if (!existsSync(file)) return next()
        res.statusCode = 200
        res.setHeader('Content-Type', 'text/html; charset=utf-8')
        res.setHeader('Cache-Control', 'no-cache')
        res.end(readFileSync(file))
      })
    },
    closeBundle() {
      if (!existsSync(templatesRoot)) return
      const outDir = resolve(process.cwd(), 'dist', 'templates')
      mkdirSync(outDir, { recursive: true })
      for (const name of readdirSync(templatesRoot)) {
        if (name.endsWith('.html')) copyFileSync(resolve(templatesRoot, name), resolve(outDir, name))
      }
    },
  }
}

// 静态发布页：base 使用相对路径，dist/ 可直接丢到任意静态托管 / CDN / 子目录
export default defineConfig({
  base: './',
  plugins: [vue(), templatesPlugin()],
  build: {
    target: 'es2020',
    cssCodeSplit: false,
    assetsInlineLimit: 4096,
  },
})