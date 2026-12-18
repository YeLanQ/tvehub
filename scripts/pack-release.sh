#!/usr/bin/env bash
# ---------------------------------------------------------------------------
# 忆数 · 产品发布站 打发布包 —— 生成可直接上传服务器的正式包（不含源码与
# node_modules，服务器无需 Node.js / pnpm）
#
# 产物：release/tvehub-release-v<版本>-<时间>.tar.gz（平铺结构，解压即用）
#   deploy.sh                       一键部署脚本
#   deploy.conf                     站点部署配置
#   nginx/tvehub-release.conf.template
#   dist/                           构建产物（已含 dist/bundle/ 安装包）
#   DEPLOY.txt                      服务器部署步骤
#
# 用法：
#   ./scripts/pack-release.sh               pnpm build 后打包
#   ./scripts/pack-release.sh --skip-build  跳过构建，直接打现有 dist/
#   ./scripts/pack-release.sh --output /path/tvehub-release.tar.gz
# ---------------------------------------------------------------------------
set -euo pipefail

usage_fail() { echo "[pack] $*" >&2; exit 1; }

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

DO_BUILD=1
OUT=""
while [ $# -gt 0 ]; do
  case "$1" in
    --skip-build) DO_BUILD=0; shift ;;
    --output)     OUT="${2:?}"; shift 2 ;;
    *) usage_fail "未知参数: $1（支持 --skip-build / --output <file>）" ;;
  esac
done

if [ "$DO_BUILD" = "1" ]; then
  command -v pnpm >/dev/null 2>&1 || usage_fail "未检测到 pnpm —— 请安装 Node.js 18+ 与 pnpm，或加 --skip-build 使用现有 dist/"
  if [ ! -d node_modules ]; then
    echo "[pack] 安装依赖（pnpm install --frozen-lockfile）…"
    pnpm install --frozen-lockfile
  fi
  echo "[pack] 构建站点（pnpm build）…"
  pnpm build
fi
[ -f dist/index.html ] || usage_fail "缺少构建产物 dist/index.html —— 先执行 pnpm build"

STAMP="$(date +%Y%m%d-%H%M%S)"
VERSION="$(sed -n -E 's/.*"version"[[:space:]]*:[[:space:]]*"([^"]+)".*/\1/p' package.json | head -1)"
VERSION="${VERSION:-0.0.0}"
if [ -z "$OUT" ]; then
  OUT="$ROOT/release/tvehub-release-v${VERSION}-${STAMP}.tar.gz"
fi
mkdir -p "$(dirname "$OUT")"

STAGE="$(mktemp -d "${TMPDIR:-/tmp}/tvehub-release-pack.XXXXXX")"
trap 'rm -rf "$STAGE"' EXIT

cp deploy.sh "$STAGE/deploy.sh"
chmod +x "$STAGE/deploy.sh"
cp deploy.conf "$STAGE/deploy.conf"
mkdir -p "$STAGE/nginx" "$STAGE/dist"
cp nginx/tvehub-release.conf.template "$STAGE/nginx/tvehub-release.conf.template"
cp DEPLOY.txt "$STAGE/DEPLOY.txt"
cp -R dist/. "$STAGE/dist/"

# 安装包同步进 dist/bundle/（与 GitHub Actions / deploy.sh 同源）
if [ -d bundle ] && [ -n "$(ls -A bundle 2>/dev/null || true)" ]; then
  rm -rf "$STAGE/dist/bundle"
  mkdir -p "$STAGE/dist/bundle"
  cp -R bundle/. "$STAGE/dist/bundle/"
  echo "[pack] 安装包已打入 dist/bundle/（$(ls -1 "$STAGE/dist/bundle" | wc -l | tr -d ' ') 个文件）"
else
  echo "[pack] 警告：bundle/ 为空或不存在——发布包不含安装包"
fi

# 平铺归档：解压到目标目录即用（无需 --strip-components）
tar -C "$STAGE" -czf "$OUT" DEPLOY.txt deploy.sh deploy.conf nginx dist

SIZE="$(du -h "$OUT" | cut -f1)"
echo "[pack] 发布包已生成: $OUT（$SIZE）"
if command -v sha256sum >/dev/null 2>&1; then
  sha256sum "$OUT" | awk '{print "[pack] sha256: " $1}'
elif command -v shasum >/dev/null 2>&1; then
  shasum -a 256 "$OUT" | awk '{print "[pack] sha256: " $1}'
fi