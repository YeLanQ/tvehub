# 忆数创作台 · 产品发布站

> 化繁为简，创意就在指尖。

面向每周迭代的单页产品发布站。Vue 3 + TypeScript + Vite + pnpm，极简黑白毛玻璃风格：跟随系统在纯黑 / 纯白之间切换，无阴影、无彩色、无 3D / Canvas 运行时。`dist/` 为纯静态产物（相对路径），可直接部署到任意静态托管 / CDN / 子目录。

![hero](docs/preview/hero.png)

## 快速开始

环境：Node.js 18+、pnpm

```bash
pnpm install
pnpm dev        # 本地开发
pnpm build      # 类型检查 + 生产构建，产物在 dist/
pnpm preview    # 预览构建产物
```