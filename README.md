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

## 部署

推送到 `main` 或手动触发 `.github/workflows/deploy.yml`：安装依赖 → `pnpm build` → 将 `bundle/` 复制到 `dist/bundle/` → 发布到 GitHub Pages。首次使用需在仓库 **Settings → Pages** 将 Source 设为 **GitHub Actions**。

## 修改指引

| 要改什么 | 改哪里 |
| --- | --- |
| 产品、下载入口与顺序 | `src/content/products.ts` |
| 首页文案、区块编排、导航 | `src/content/blueprint.ts` |
| 站点标题 / 描述 / 页脚 | `src/content/site.ts` |
| 配色、圆角、毛玻璃等主题变量 | `src/design/theme.css` |
| 区块结构或转场效果 | `src/system/sections/`、`src/composables/useDive.ts` |

下载链接 `href`：`./bundle/…` 相对路径直接下载；`http(s)://…` 新标签跳转；`'#'` 弹出占位提示。

## 目录结构

```
src/
  App.vue                 装配壳：blueprint × registry → 多层舞台、Toast
  design/                 tokens.css / theme.css / base.css
  content/                site.ts / products.ts / blueprint.ts
  system/                 registry.ts、sections/、ui/、backdrop/
  composables/            useDive.ts（场景切换）、downloadToast.ts
bundle/                   安装包（构建/部署时复制到 dist/bundle/）
docs/preview/             场景预览截图
```

## 交互

滚轮 / 触控板一次切换一层（约 0.95s 镜头潜入转场），支持方向键、`PageUp` `PageDown` `Space` `Home` `End`、顶部悬浮导航与 `#hero` `#fleet` `#flagship` `#finale` 深链；移动端为原生触摸滚动 + 整屏吸附；`prefers-reduced-motion: reduce` 时关闭 3D 过渡，改为淡入淡出。