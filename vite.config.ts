import { defineConfig } from 'vite'
import vue from '@vitejs/plugin-vue'

// 静态发布页：base 使用相对路径，dist/ 可直接丢到任意静态托管 / CDN / 子目录
export default defineConfig({
  base: './',
  plugins: [vue()],
  build: {
    target: 'es2020',
    cssCodeSplit: false,
    assetsInlineLimit: 4096,
  },
})