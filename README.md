# 忆数创作台 · 产品发布站

> 化繁为简，创意就在指尖。

面向**每周迭代**设计的单页产品发布站：**单页形态 · 多层结构**。  
产品形态、区块编排、设计语言各自独立成层 —— 换设计语言或换产品只动对应层的数据 / CSS，不需要重写页面。

- **技术栈**：Vue 3（`<script setup>` + TypeScript）+ Vite + pnpm（零 3D / Canvas 运行时；背景只有一块纯色）
- **视觉**：极简黑白毛玻璃 —— 深色系统下是纯黑底 + 纯白文字，浅色系统下自动切到纯白底 + 纯黑文字（`prefers-color-scheme`）；卡片与按钮为半透明浮动玻璃（`backdrop-filter` 毛玻璃 + 细边高光），无阴影、无彩色、无外发光，避免审美疲劳
- **背景表达**：没有装饰层，只有跟随浏览器主题的纯色底；把注意力完全留给排版、下载入口与镜头潜入式转场
- **下载入口**：忆数创作台、忆数空间 · 卡片获取按钮 + 旗舰下载台 + 结尾快捷下载；华为应用市场作为应用商店入口直接跳转，不展示为安装包下载
- **文案口径**：全站中文文案不中英文混排；不展示版本号、安装包文件名、便携版或工具数量

![hero](docs/preview/hero.png)

深色系统下（`docs/preview/hero-dark.png`）：

![hero dark](docs/preview/hero-dark.png)

## 快速开始

环境：Node.js 18+、pnpm

```bash
pnpm install
pnpm dev        # 本地开发
pnpm build      # 类型检查 + 生产构建，产物在 dist/
pnpm preview    # 预览构建产物
```

`dist/` 为纯静态文件（`base: './'`，资源使用相对路径），可直接部署到任意静态托管 / CDN / 子目录。

### GitHub Actions 自动部署

`.github/workflows/deploy.yml` 会在推送到 `main` 或手动触发时自动构建并发布到 GitHub Pages：

- 安装依赖（pnpm + Node 22）并执行 `pnpm build`
- 将 `bundle/` 安装包复制到 `dist/bundle/`，保证相对路径下载可用
- 上传 `dist/` 为 Pages 产物并部署

首次使用需在仓库 **Settings → Pages → Build and deployment** 将 Source 设为 **GitHub Actions**。

### Nginx 一键部署（Linux 服务器）

服务器**只接收发布包**（纯静态产物，不含源码与 node_modules，无需 Node.js / pnpm），流程分两步：

**1. 本地 / CI 打发布包**（`deploy.sh` 与 studio 部署脚本同源设计）

```bash
pnpm pack:release                   # 等价于 ./scripts/pack-release.sh：pnpm build → 打 release/tvehub-release-v*.tar.gz
./scripts/pack-release.sh --skip-build   # 跳过构建，直接打现有 dist/
```

发布包内含：`deploy.sh`、`deploy.conf`、`nginx/tvehub-release.conf.template`、`dist/`（已含 `dist/bundle/` 安装包）、`DEPLOY.txt`。

**2. 上传到服务器解压并部署**（服务器需已安装 nginx，脚本不代装）

```bash
scp release/tvehub-release-v*.tar.gz user@server:/tmp/
ssh user@server
sudo mkdir -p /opt/tvehub-release && sudo chown "$USER" /opt/tvehub-release
tar -xzf /tmp/tvehub-release-v*.tar.gz -C /opt/tvehub-release
cd /opt/tvehub-release

./deploy.sh                         # 明文 HTTP 80：同步 dist/ 到 /var/www/tvehub-release → 配 nginx → reload → 探活
./deploy.sh --domain example.com --cert /etc/letsencrypt/live/example.com/fullchain.pem \
            --key /etc/letsencrypt/live/example.com/privkey.pem   # TLS + 80→443 + HTTP/2
./deploy.sh --print-conf            # 只打印渲染后的 nginx 配置（零副作用）
./deploy.sh --dry-run               # 渲染到 run/ 并预演，不发布不装配置
./deploy.sh --wire-include          # 主配置没有 include 通配时自动接线（备份 + 校验失败还原）
```

- 服务器上脚本自动识别发布包形态：跳过构建，直接使用包内 `dist/`；配置可写在 `deploy.conf`（`DOMAIN` / `CERT` / `KEY` / `WEB_ROOT` / `BUILD`），命令行参数优先；模板在 `nginx/tvehub-release.conf.template`
- 站点目录缺省 `/var/www/tvehub-release`（独立于部署包，nginx 可读）；重跑脚本 = 同步新包并 reload；`nginx -t` 失败自动回滚本次配置
- 网关只做静态伺服 + TLS + 压缩 / 连接闸：`/assets/` 带哈希资源长缓存、`/bundle/` 安装包附件下载（支持 Range 断点续传）、`index.html` 不缓存
- 直接在仓库源码目录执行 `./deploy.sh` 也可以：有 pnpm 自动构建，没装 pnpm 则用现有 `dist/`；未装 nginx 会报错并给出安装命令

## 空间分层（由下至上）

| 层级 | 位置 | 说明 |
| --- | --- | --- |
| 1 背景层 | `system/backdrop/OceanBackdrop.vue` | 一块跟随浏览器浅色 / 深色的纯色底，无渐变、无粒子、无动画 |
| 2 内容层 | `system/sections/*` + `ProductCard` 等 | 镜头潜入下一层时，每层内容仍保留 3D 纵深转场（前后景 `translateZ` 分层）；卡片与按钮为无阴影的半透明毛玻璃浮动面板 |
| 3 导航层 | `system/ui/DepthHud.vue` | 顶部一条极简悬浮导航（当前项为反色胶囊），不再有深度轨与读数 |
| 4 全局提示 | `.toast` | 下载占位提示 |

## 多层结构（L0 → L5）

```
L0 设计令牌   src/design/tokens.css     字体 / 缓动 / 时长 / 层级 / 安全区（与视觉语言无关的常量）
L1 主题       src/design/theme.css      唯一主题：极简黑白语义变量；默认深色（#000 底），
                                         @media (prefers-color-scheme: light) 切到浅色（#fff 底）
L0 基础样式   src/design/base.css       全局 reset、舞台/场景/吸附锚点、排版、反色按钮、Toast
L2 内容层     src/content/products.ts   产品矩阵与下载入口
              src/content/site.ts       标题 / 描述 / 页脚等站点信息
L3 蓝图层     src/content/blueprint.ts  单页由哪些区块按什么顺序组成 + 每个区块的文案/变体 + 导航节点元信息 + 深链 key
L4 系统层     src/system/registry.ts    区块类型 → 组件 的注册表
              src/system/sections/*.vue 四类区块组件（只读 spec，不认识具体产品与颜色）
              src/system/ui/*.vue       ProductCard / DepthHud / 图标
              src/system/backdrop/*     OceanBackdrop（纯色背景）
L5 装配壳     src/App.vue               把 blueprint × registry 渲染为多层舞台，Toast
```

依赖方向严格单向：`L5 → L4 → L3/L2 → L1 → L0`。区块组件里没有硬编码的色值或产品名。

## 每周更新 Playbook

| 这周想改什么 | 只改哪里 | 不用动 |
| --- | --- | --- |
| 发新版 / 加产品 / 改入口与下载链接 | `src/content/products.ts` | 所有组件、样式 |
| 首页文案、区块顺序、增删区块、导航名称 | `src/content/blueprint.ts` | 组件、样式 |
| 站点标题 / 描述 / 页脚 | `src/content/site.ts` | 组件、样式 |
| 换设计语言（配色 / 圆角 / 表面 / 细线） | 直接改 `src/design/theme.css` 里的语义变量 | 组件、内容、蓝图 |
| 微调某类区块的结构或交互 | 只改 `src/system/sections/` 里对应的那一个 `.vue` | 其他区块 |

### 例 1：加一个新产品

1. 在 `src/content/products.ts` 的 `products` 数组追加一项（`id / name / role / tagline / summary / specs / downloads / glyph`）。
2. 在 `blueprint.ts` 的 `matrix` 区块 `props.productIds`（可选）与 `finale.productIds` 里放上它的 `id`；首屏统计、结尾快捷下载会自动跟随。
3. `pnpm build`。卡片、下载台里的产品名全部自动生效。

### 例 2：换一套设计语言

站点只有一个设计语言、没有主题切换。直接编辑 `src/design/theme.css` 的语义变量即可整体换风格：

- 配色：`--accent-rgb` / `--accent-ink` / `--line-rgb` / `--ink*`
- 形状：`--r-card` / `--r-panel` / `--r-md` / `--r-sm`
- 表面与细线：`--glass-float` / `--glass-float-hover` / `--glass-btn` / `--glass-btn-hover` / `--glass-edge` / `--glass-edge-hi` / `--glass-blur` / `--glass-sat` / `--line` / `--line-strong`（所有阴影保持 `none`）
- 背景：`--bg`；浅色覆盖集中在 theme.css 底部的 `@media (prefers-color-scheme: light)`
- 潜入转场的景深 / 倾角 / 侧倾幅度：`src/composables/useDive.ts` 的 `apply()`（各层 `tz / ty / rx / ry / rz / opacity / blur`）与 `roll`；缓动时长在 `go()` 的 `dur = 950`

### 例 3：调整区块编排

- 删除 / 重排 `blueprint` 数组项：顶部导航、滚动吸附、`#key` 深链、CTA 目标全部自动跟随。
- 每个区块的 `scene` 决定它在导航里的名称与短名（`name` / `navLabel`）。
- 想让同一类区块出现两次：复制一项、换 `key` 和 `props` 即可（注册表按 `type` 复用组件）。
- 新增区块类型：在 `blueprint.ts` 的 `SectionPropsMap` 加 props 类型 → 写 `src/system/sections/XxxSection.vue` → 在 `registry.ts` 注册。

## 交互说明

| 操作 | 效果 |
| --- | --- |
| 滚轮 / 触控板 | 一次手势切换一层（约 0.95s 缓入缓出的镜头潜入动画，期间暂停吸附以完整呈现 3D 转场） |
| `↑` `↓` `PageUp` `PageDown` `Space` `Home` `End` | 场景切换（同一套潜入动画） |
| 顶部悬浮导航 | 点击直达对应场景 |
| 地址栏 hash | `#hero` `#fleet` `#flagship` `#finale` 深链直达（滚动时自动同步） |
| 移动端 | 原生触摸滚动 + `scroll-snap` 整屏吸附（触摸拖动时立即让出动画控制权） |

## 下载链接

`src/content/products.ts` 中每条下载的 `href`：

- `./bundle/…`：相对路径下载，由服务器按站点根路径自动补全（`tvehub-x64-setup.exe`、`tvehub-release.apk`、`memora-release.apk`），点击直接下载
- `http(s)://…`：新标签页直接跳转（华为应用市场入口即此类，并标记 `store: true`）
- `'#'`：弹出「下载链接待接入」Toast（当前占位，如忆数空间 Windows 版）

## 目录结构

```
src/
  App.vue                      装配壳：blueprint × registry → 舞台、Toast
  main.ts                      引入令牌/主题/基础样式
  design/
    tokens.css                 L0 设计令牌（含 z 轴层级 --z-ambient）
    base.css                   L0 基础样式：reset、舞台、排版、反色按钮、Toast
    theme.css                  L1 唯一主题：极简黑白语义变量（深色默认 + 浅色覆盖）
  content/
    site.ts                    L2 站点信息
    products.ts                L2 产品矩阵与下载入口
    blueprint.ts               L3 区块编排与文案（导航节点一并派生）
  system/
    registry.ts                L4 区块类型 → 组件
    sections/                  L4 Hero / Matrix / Showcase / Finale 区块组件
    ui/                        L4 DepthHud / ProductCard / ProductGlyph / PlatformIcon
    backdrop/                  L4 OceanBackdrop（纯色背景）
  composables/
    useDive.ts                 场景切换机：滚动进度 → 3D 转场（Z 深度 / 俯仰 / 偏航 / 滚转 / 侧倾）、缓动切入动画、滚轮手势、键盘、hash 深链
    downloadToast.ts           下载点击统一处理
docs/preview/                  各场景预览截图
deploy.sh                      Linux 一键部署（nginx 静态站点形态，见上文）
deploy.conf                    部署配置（域名 / 证书 / 发布目录 / 构建策略）
DEPLOY.txt                     发布包内的服务器部署说明
scripts/pack-release.sh        打发布包（生成 release/tvehub-release-v*.tar.gz）
nginx/                         nginx 站点配置模板（deploy.sh 渲染后安装）
```

## 可访问性与降级

- `prefers-reduced-motion: reduce`：关闭 3D 过渡，场景淡入淡出
- 背景只有一块纯色（`--bg`），跟随浏览器 `prefers-color-scheme` 自动切换黑白；无 WebGL / Canvas 动画运行时，移动端也保持轻量
- 小屏：内容转场简化，保证可读与流畅
- 焦点可见（`:focus-visible`）、语义化按钮与 `aria-label`、Toast 使用 `role="status"`
- 矮屏 / 窄屏下，产品矩阵区域在场景内局部滚动，不破坏整屏吸附