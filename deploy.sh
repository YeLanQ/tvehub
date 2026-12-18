#!/usr/bin/env bash
# ---------------------------------------------------------------------------
# 忆数 · 产品发布站 一键部署 —— nginx 静态站点形态（Linux 服务器）
#
# 语义（与 studio 的 deploy.sh 同源设计）：运维服务器已装 nginx 即可直接部署；
# 本脚本不代装 nginx——未检测到时直接报错并给出安装提示。
#
# 一次做完：
#   ① 构建：pnpm build（有 pnpm 时自动；--skip-build 用现有 dist/）
#   ② 物料就位：bundle/ 安装包同步进 dist/bundle/（相对路径下载可用）
#   ③ 发布：dist/ 同步到 WEB_ROOT（缺省 /var/www/tvehub-release，nginx 可读）
#   ④ 渲染 nginx/tvehub-release.conf.template（bash 原生 ${var//} 全量替换——
#      不用 sed，多行替换在 sed 里必炸）
#   ⑤ 安装到 nginx 主配置 include 解析出的站点目录，nginx -t 校验，失败自动
#      摘除本次配置回滚（含本轮接线的主配置改动），线上不动
#   ⑥ reload nginx → 网关探活（/ 返回 200 且正文命中站点标记 = 通；
#      DOMAIN=_ 时补 localhost 探活）
#
# 分层纪律：网关只做静态伺服 / TLS 终结 / 压缩 / 连接层闸门；缓存策略见模板：
# /assets/ 带哈希长缓存、/bundle/ 安装包附件下载（Range 断点续传）、
# index.html 不缓存。
#
# 用法：
#   ./deploy.sh                        明文 HTTP 80 形态（先跑通，TLS 后补）
#   ./deploy.sh --domain a.b.c --cert /p/fullchain.pem --key /p/privkey.pem
#                                      TLS 终结 + 80→443 重定向 + HTTP/2
#   ./deploy.sh --print-conf           只渲染网关配置到 stdout（零副作用）
#   ./deploy.sh --dry-run              渲染落 run/ 并预演命令，不构建不发布
#   ./deploy.sh --wire-include         主配置缺 include 通配时（源码自编译默认
#                                      布局）自动接线：备份原件 → 插 include →
#                                      nginx -t 校验 → 失败自动还原
# 可选：--web-root /var/www/tvehub-release  --skip-build  --build
#
# 部署配置：deploy.conf（与脚本同目录，存在即读取；CLI 参数优先于配置值）。
# ---------------------------------------------------------------------------

set -euo pipefail

usage_fail() { echo "[deploy] $*" >&2; exit 1; }

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
cd "$SCRIPT_DIR"

# ---------------------------------------------------------------------------
# ⓪ 配置加载：内置缺省 < deploy.conf < 命令行参数（三层覆盖，后者胜）
# ---------------------------------------------------------------------------
DOMAIN="_"
WEB_ROOT="/var/www/tvehub-release"
CERT=""
KEY=""
BUILD="auto"
WIRE_INCLUDE=""
MODE="deploy"

# deploy.conf 只放 KEY=值 行（值含空格/特殊字符用单引号包裹）；本文件由运维
# 持有，被 source 执行——勿在 conf 里写语句以外的内容
if [ -f deploy.conf ]; then
  . ./deploy.conf || usage_fail "deploy.conf 语法错误（格式：KEY='值'，值含空格/特殊字符用单引号包裹）"
fi

while [ $# -gt 0 ]; do
  case "$1" in
    --domain)       DOMAIN="${2:?}"; shift 2 ;;
    --web-root)     WEB_ROOT="${2:?}"; shift 2 ;;
    --cert)         CERT="${2:?}"; shift 2 ;;
    --key)          KEY="${2:?}"; shift 2 ;;
    --skip-build)   BUILD="never"; shift ;;
    --build)        BUILD="always"; shift ;;
    --wire-include) WIRE_INCLUDE=1; shift ;;
    --print-conf)   MODE="print-conf"; shift ;;
    --dry-run)      MODE="dry-run"; shift ;;
    *) usage_fail "未知参数: $1（支持 --domain/--web-root/--cert/--key/--skip-build/--build/--wire-include/--print-conf/--dry-run，或填 deploy.conf）" ;;
  esac
done

case "$BUILD" in
  auto | always | never) ;;
  *) usage_fail "BUILD 只能是 auto / always / never: $BUILD" ;;
esac
if { [ -n "$CERT" ] && [ -z "$KEY" ]; } || { [ -z "$CERT" ] && [ -n "$KEY" ]; }; then
  usage_fail "--cert 与 --key 必须成对给出"
fi
[ -z "$CERT" ] || [ -f "$CERT" ] || usage_fail "证书文件不存在: $CERT"
[ -z "$KEY" ] || [ -f "$KEY" ] || usage_fail "私钥文件不存在: $KEY"

# WEB_ROOT 归一化为绝对路径；拒绝系统根与项目根（防止误删或暴露源码）
[ -n "$WEB_ROOT" ] || usage_fail "--web-root 不能为空"
case "$WEB_ROOT" in
  /*) ;;
  *) WEB_ROOT="$SCRIPT_DIR/$WEB_ROOT" ;;
esac
while [ "$WEB_ROOT" != "/" ] && [ "${WEB_ROOT%/}" != "$WEB_ROOT" ]; do
  WEB_ROOT="${WEB_ROOT%/}"
done
[ "$WEB_ROOT" != "/" ] || usage_fail "--web-root 不能是系统根目录 /"
WEB_ROOT_REAL="$(realpath -m "$WEB_ROOT" 2>/dev/null || printf '%s' "$WEB_ROOT")"
SCRIPT_DIR_REAL="$(realpath -m "$SCRIPT_DIR" 2>/dev/null || printf '%s' "$SCRIPT_DIR")"
[ "$WEB_ROOT_REAL" != "$SCRIPT_DIR_REAL" ] || usage_fail "--web-root 不能是项目根目录（会暴露源码），请用独立发布目录"

TPL="nginx/tvehub-release.conf.template"
[ -f "$TPL" ] || usage_fail "缺少网关配置模板 $TPL（仓库文件不完整）"

# ---------------------------------------------------------------------------
# ① 渲染：占位符逐字节替换（多行值由 bash 原生替换承载）
# ---------------------------------------------------------------------------
# DOMAIN=_（任意 Host）= 声明 default_server + 抢注 localhost 名字：发行版
# 默认站点（server_name localhost + default_server）会抢答裸 IP / localhost
# 请求（studio 真机实证：裸 IP 被默认站答 404、localhost 被截成 Welcome to
# nginx）。填真实域名则精确 server_name 匹配优先，无需 default_server。
DEFAULT_SV=""
SERVER_NAME="$DOMAIN"
if [ "$DOMAIN" = "_" ]; then
  DEFAULT_SV=" default_server"
  SERVER_NAME="_ localhost"
fi

if [ -n "$CERT" ]; then
  MAIN_LISTEN="443 ssl$DEFAULT_SV"
  SSL_LINES="    ssl_certificate     $CERT;
    ssl_certificate_key $KEY;"
  REDIRECT_BLOCK="server {
    listen 80$DEFAULT_SV;
    server_name $SERVER_NAME;
    return 301 https://\$host\$request_uri;
}"
else
  MAIN_LISTEN="80$DEFAULT_SV"
  SSL_LINES="    # 未配置证书：明文 HTTP 形态（生产建议 certbot 签发后带 --cert/--key 重跑）"
  REDIRECT_BLOCK="# （无证书形态：无 80→443 重定向块）"
fi

HTTP2_LINE="    # HTTP/2 未启用（服务器未检测到 nginx 或版本 < 1.25.1）"
NGINX_BIN="$(command -v nginx 2>/dev/null || true)"
if [ -n "$NGINX_BIN" ]; then
  NGINX_VER="$("$NGINX_BIN" -v 2>&1 | sed -n -E 's/.*nginx\/([0-9]+\.[0-9]+\.[0-9]+).*/\1/p')"
  if [ -n "$NGINX_VER" ] && [ "$(printf '%s\n%s\n' "$NGINX_VER" "1.25.1" | sort -V | head -1)" = "1.25.1" ]; then
    HTTP2_LINE="    http2 on;"
  fi
elif [ "$MODE" = "print-conf" ]; then
  HTTP2_LINE="    http2 on;   # （--print-conf 预览假定现代 nginx）"
fi

TPL_TEXT="$(cat "$TPL")"
CONF="${TPL_TEXT//__DOMAIN__/$SERVER_NAME}"
CONF="${CONF//__WEB_ROOT__/$WEB_ROOT}"
CONF="${CONF//__MAIN_LISTEN__/$MAIN_LISTEN}"
CONF="${CONF//__SSL_LINES__/$SSL_LINES}"
CONF="${CONF//__HTTP2__/$HTTP2_LINE}"
CONF="${CONF//__REDIRECT_BLOCK__/$REDIRECT_BLOCK}"
if printf '%s' "$CONF" | grep -q '__'; then
  usage_fail "渲染后仍有占位符残留（模板与部署脚本失配）"
fi

if [ "$MODE" = "print-conf" ]; then
  printf '%s\n' "$CONF"
  exit 0
fi

mkdir -p run
printf '%s\n' "$CONF" > run/tvehub-release.conf.rendered

if [ "$MODE" = "dry-run" ]; then
  echo "[deploy] dry-run：渲染稿已落 run/tvehub-release.conf.rendered（未构建、未发布、未装配置）"
  echo "[deploy] 将执行：准备站点产物（BUILD=$BUILD）→ 发布到 $WEB_ROOT（含 bundle/）"
  echo "[deploy]           cp run/tvehub-release.conf.rendered → nginx 配置目录/tvehub-release.conf"
  echo "[deploy]           nginx -t && reload（或启动 nginx）→ 网关探活"
  exit 0
fi

# ---------------------------------------------------------------------------
# ② nginx 就位检查：不代装，缺失即报错（静态站没有直链兜底形态）
# ---------------------------------------------------------------------------
if [ -z "$NGINX_BIN" ]; then
  usage_fail "未检测到 nginx —— 请先安装（apt install nginx / yum install nginx / apk add nginx）后重跑本脚本"
fi

SUDO=""
if [ "$(id -u)" != "0" ]; then
  command -v sudo >/dev/null 2>&1 || usage_fail "安装网关配置需要 root：请 sudo 重跑或以 root 执行"
  SUDO="sudo"
fi

# ---------------------------------------------------------------------------
# ③ 构建 + 物料就位 + 发布到 WEB_ROOT
# 两种运行形态：
#   · 源码树（仓库根执行）：有 pnpm 即构建（BUILD=auto/always）
#   · 发布包（pack-release.sh 产物，无 package.json/src）：直接用包内 dist/，
#     服务器无需 Node.js / pnpm
# ---------------------------------------------------------------------------
HAS_SOURCE=0
if [ -f package.json ] && [ -f pnpm-lock.yaml ] && [ -d src ]; then
  HAS_SOURCE=1
fi

NEED_BUILD=0
case "$BUILD" in
  always)
    [ "$HAS_SOURCE" = "1" ] || usage_fail "这是发布包（不含源码），无法现场构建——请在构建机重新打发布包，或改用 BUILD=auto/never"
    NEED_BUILD=1
    ;;
  never) ;;
  auto)
    if [ "$HAS_SOURCE" = "1" ] && command -v pnpm >/dev/null 2>&1; then
      NEED_BUILD=1
    elif [ "$HAS_SOURCE" = "1" ]; then
      [ -f dist/index.html ] || usage_fail "缺少构建产物 dist/index.html 且未安装 pnpm —— 请先在构建机执行 pnpm build 后上传，或安装 Node.js 18+ 与 pnpm"
      echo "[deploy] 未检测到 pnpm —— 跳过构建，使用现有 dist/"
    else
      [ -f dist/index.html ] || usage_fail "发布包缺少 dist/index.html（包不完整，请重新打发布包）"
      echo "[deploy] 发布包形态（无源码树）——跳过构建，使用包内 dist/"
    fi
    ;;
esac

if [ "$NEED_BUILD" = "1" ]; then
  command -v pnpm >/dev/null 2>&1 || usage_fail "BUILD=$BUILD 需要 pnpm，但未检测到 pnpm"
  if [ ! -d node_modules ]; then
    echo "[deploy] 安装依赖（pnpm install --frozen-lockfile）…"
    pnpm install --frozen-lockfile
  fi
  echo "[deploy] 构建站点（pnpm build）…"
  pnpm build
fi
[ -f dist/index.html ] || usage_fail "构建产物缺失 dist/index.html——无法部署"

# bundle/ 安装包同步进 dist/bundle/（与 GitHub Actions 同源，相对路径下载可用）；
# 发布包已预置 dist/bundle/，无顶层 bundle/ 时直接沿用
if [ -d bundle ] && [ -n "$(ls -A bundle 2>/dev/null || true)" ]; then
  rm -rf dist/bundle
  mkdir -p dist/bundle
  cp -R bundle/. dist/bundle/
  echo "[deploy] 安装包已同步到 dist/bundle/（$(ls -1 dist/bundle | wc -l | tr -d ' ') 个文件）"
elif [ -d dist/bundle ] && [ -n "$(ls -A dist/bundle 2>/dev/null || true)" ]; then
  echo "[deploy] 使用已预置的 dist/bundle/（$(ls -1 dist/bundle | wc -l | tr -d ' ') 个文件）"
else
  echo "[deploy] 警告：未找到安装包（bundle/ 或 dist/bundle/ 为空）——下载入口可能 404"
fi

DIST_REAL="$(realpath -m "$SCRIPT_DIR/dist" 2>/dev/null || printf '%s' "$SCRIPT_DIR/dist")"
if [ "$WEB_ROOT_REAL" = "$DIST_REAL" ]; then
  echo "[deploy] WEB_ROOT 即 dist/ 目录——跳过发布拷贝"
else
  $SUDO mkdir -p "$WEB_ROOT"
  if command -v rsync >/dev/null 2>&1; then
    $SUDO rsync -a --delete dist/ "$WEB_ROOT/"
  else
    $SUDO cp -R dist/. "$WEB_ROOT/"
    echo "[deploy] 未检测到 rsync——已增量覆盖拷贝（旧指纹文件可能残留，无害）"
  fi
  $SUDO chmod -R a+rX "$WEB_ROOT"
  # SELinux（RHEL 系）：确保发布目录上下文为 httpd 可读
  if command -v getenforce >/dev/null 2>&1 && [ "$(getenforce 2>/dev/null || true)" = "Enforcing" ] && command -v restorecon >/dev/null 2>&1; then
    $SUDO restorecon -R "$WEB_ROOT" 2>/dev/null || true
  fi
  echo "[deploy] 站点文件已发布到 $WEB_ROOT"
fi

# ---------------------------------------------------------------------------
# ④ 安装配置 + nginx -t（失败回滚，线上不动）
# 站点目录判定与 studio 同源：唯一权威 = nginx 主配置的 include 目录通配
# （conf.d / sites-enabled / Alpine http.d / 相对通配通吃；include 只认块内
# 深度≥1，顶层 modules-enabled 不误中）。主配置没有通配时绝不装死目录——
# 目录存在但没被 include，nginx 根本不加载；此时给 --wire-include 自动接线。
# ---------------------------------------------------------------------------
LINKED=""
WIRED=""
MAIN_CONF="$("$NGINX_BIN" -V 2>&1 | sed -n -E 's/.*--conf-path=([^ ]+).*/\1/p')"
if [ -z "$MAIN_CONF" ] || [ ! -f "$MAIN_CONF" ]; then
  MAIN_CONF=""
  for _c in /etc/nginx/nginx.conf /usr/local/nginx/conf/nginx.conf /usr/local/etc/nginx/nginx.conf; do
    if [ -f "$_c" ]; then MAIN_CONF="$_c"; break; fi
  done
fi

# $1=主配置所在目录 $2=主配置文件 → 输出主配置 include 通配解析出的目录（无则空）
detect_inc_dir() {
  awk -v cdir="$1" '
    {
      line = $0
      sub(/#.*/, "", line)
      depth += gsub("[{]", "{", line)
      depth -= gsub("[}]", "}", line)
      if (depth >= 1) {
        sub(/^[ \t]+/, "", line)
        n = split(line, a, /[ \t]+/)
        if (n >= 2 && a[1] == "include" && a[2] ~ /\*/) {
          p = a[2]
          sub(/;.*$/, "", p)
          if (p != "") {
            sub(/[^/]*$/, "", p)
            if (substr(p, 1, 1) != "/") p = cdir "/" p
            sub(/\/$/, "", p)
            print p
            exit
          }
        }
      }
    }' "$2"
}

# --wire-include：主配置缺 include 通配时自动接线。插在 http { 块首——conf.d
# 先于主配置内置 server 块加载，server_name 同名冲突时（内置默认站的
# localhost）我们先注册；备份原件（.tvehub-bak，不覆盖已有备份），nginx -t
# 失败时还原。已接线则幂等跳过。
if [ "$WIRE_INCLUDE" = "1" ]; then
  if [ -z "$MAIN_CONF" ] || [ ! -f "$MAIN_CONF" ]; then
    usage_fail "--wire-include 需要 nginx 主配置（conf-path 与常见路径均未找到）"
  fi
  if [ -n "$(detect_inc_dir "$(dirname "$MAIN_CONF")" "$MAIN_CONF")" ]; then
    echo "[deploy] 主配置已有 include 通配，无需接线"
  else
    if [ ! -f "$MAIN_CONF.tvehub-bak" ]; then
      $SUDO cp "$MAIN_CONF" "$MAIN_CONF.tvehub-bak"
    fi
    HTTP_LINE="$(grep -nm1 -E '^[[:space:]]*http[[:space:]]*\{' "$MAIN_CONF" | cut -d: -f1)"
    [ -n "$HTTP_LINE" ] || usage_fail "未定位到 http {} 块（主配置布局非预期）——请手工在 http { 行后加 include 后重跑"
    $SUDO sed -i "${HTTP_LINE}a\\    include /etc/nginx/conf.d/*.conf;" "$MAIN_CONF"
    WIRED=1
    echo "[deploy] 已在 $MAIN_CONF 的 http {} 块首接上 include（原件备份: $MAIN_CONF.tvehub-bak；-t 失败自动还原）"
  fi
fi

CONF_PATH=""
CONF_DIR=""
if [ -n "$MAIN_CONF" ] && [ -f "$MAIN_CONF" ]; then
  # 发行版主配置可能自带与我们模板相同的 http 级通用指令（Ubuntu 预置
  # types_hash_max_size 2048 等）——http 级同名指令重复即 emerg。渲染稿按主
  # 配置实况剔除我们的同名行：这类通用调优指令只该存在一份，主配置有就让
  # 主配置说了算。自定义命名（log_format tvehub_main / map / limit_conn_zone
  # tvehub_perip）不会撞名，不在剔除列。
  for _d in types_hash_max_size server_tokens; do
    if grep -qE "^[[:space:]]*$_d[[:space:]]" "$MAIN_CONF"; then
      sed -i "/^[[:space:]]*$_d[[:space:]]/d" run/tvehub-release.conf.rendered
      echo "[deploy] 主配置已有 $_d——渲染稿剔除本条避免 http 级重复"
    fi
  done
  CONF_DIR="$(dirname "$MAIN_CONF")"
  INCLUDE_DIR="$(detect_inc_dir "$CONF_DIR" "$MAIN_CONF")"
  if [ -n "$INCLUDE_DIR" ] && [ ! -d "$INCLUDE_DIR" ]; then
    $SUDO mkdir -p "$INCLUDE_DIR"
  fi
  if [ -n "$INCLUDE_DIR" ] && [ -d "$INCLUDE_DIR" ]; then
    CONF_PATH="$INCLUDE_DIR/tvehub-release.conf"
    $SUDO cp run/tvehub-release.conf.rendered "$CONF_PATH"
    echo "[deploy] 站点目录（主配置 include 解析）: $INCLUDE_DIR（主配置 $MAIN_CONF）"
  fi
fi
if [ -z "$CONF_PATH" ]; then
  if [ -n "$MAIN_CONF" ] && [ -f "$MAIN_CONF" ]; then
    # 主配置存在但没有可解析的 include 通配：装进任何目录都是死路，拒绝并指路
    usage_fail "主配置 $MAIN_CONF 没有 include 目录通配——nginx 不会加载装进去的站点文件。二选一：
  1) ./deploy.sh --wire-include   自动在 http {} 块首接上 include（备份原件，-t 失败自动还原）
  2) 手工在 http { 行之后加一行: include /etc/nginx/conf.d/*.conf;
     然后重跑 ./deploy.sh"
  fi
  # 主配置都找不到：退标准站点目录尽力而为（装完靠网关探活兜底验证）
  if [ -d /etc/nginx/conf.d ]; then
    CONF_PATH=/etc/nginx/conf.d/tvehub-release.conf
    $SUDO cp run/tvehub-release.conf.rendered "$CONF_PATH"
  elif [ -d /etc/nginx/sites-available ] && [ -d /etc/nginx/sites-enabled ]; then
    CONF_PATH=/etc/nginx/sites-available/tvehub-release.conf
    $SUDO cp run/tvehub-release.conf.rendered "$CONF_PATH"
    $SUDO ln -sf "$CONF_PATH" /etc/nginx/sites-enabled/tvehub-release.conf
    LINKED=1
  else
    usage_fail "未找到 nginx 主配置与标准站点目录——请把 run/tvehub-release.conf.rendered 的内容并入 http {} 块后 reload nginx"
  fi
fi
echo "[deploy] 网关配置已写入 $CONF_PATH"

NGINX_T_OUT=""
if ! NGINX_T_OUT="$($SUDO "$NGINX_BIN" -t 2>&1)"; then
  $SUDO rm -f "$CONF_PATH"
  if [ -n "$LINKED" ]; then
    $SUDO rm -f /etc/nginx/sites-enabled/tvehub-release.conf
  fi
  if [ -n "$WIRED" ] && [ -f "$MAIN_CONF.tvehub-bak" ]; then
    # 本轮接线的主配置改动一并还原（备份是原始件，不覆盖）
    $SUDO cp "$MAIN_CONF.tvehub-bak" "$MAIN_CONF"
  fi
  case "$NGINX_T_OUT" in
    *"duplicate default server"*)
      # 从 -t 错误里提取冲突文件精确路径（emerg 行自带 in <path>:<line>），
      # 让位命令直接可复制；mv 为可逆（.bak 移出 include 覆盖目录）
      CONFLICT_FILE="$(printf '%s' "$NGINX_T_OUT" | grep -oE 'in [^ ]+:[0-9]+' | head -1 | sed 's/^in //; s/:[0-9]*$//')"
      if [ -n "$CONFLICT_FILE" ]; then
        # 让位目标必须移出 include 通配覆盖目录：Debian sites-enabled 的 glob
        # 是裸 *（无扩展名过滤），原地改名 .bak 仍会被加载。统一移到主配置所
        # 在目录——任何 include 形态都不覆盖它；主配置不可知时退 /tmp。
        MOVE_DIR="${CONF_DIR:-/tmp}"
        usage_fail "nginx -t 失败：default_server 已被 $CONFLICT_FILE 声明（发行版默认站点）。让位（可逆）后重跑：
  mv $CONFLICT_FILE $MOVE_DIR/$(basename "$CONFLICT_FILE").disabled && nginx -t && nginx -s reload
  ./deploy.sh
  （若该文件是要保留的真实站点，改为 deploy.conf 填真实域名 DOMAIN=…，精确匹配不需要 default_server）"
      else
        usage_fail "nginx -t 失败：80/443 已有站点声明 default_server（发行版默认站点在抢）。两选一：
  1) 停用默认站点（Debian 系: mv /etc/nginx/sites-enabled/default /etc/nginx/sites-enabled/default.bak）
  2) deploy.conf 填真实域名 DOMAIN=example.com（精确匹配不需要 default_server）"
      fi
      ;;
    *)
      usage_fail "nginx -t 校验失败——已摘除本次配置（含本轮接线的主配置改动）。渲染稿见 run/tvehub-release.conf.rendered；nginx 输出：
$NGINX_T_OUT"
      ;;
  esac
fi
printf '%s\n' "$NGINX_T_OUT"

# reload（在跑）→ start（没跑）；systemd 优先，非 systemd 用信号
if command -v systemctl >/dev/null 2>&1 && systemctl list-unit-files 2>/dev/null | grep -q '^nginx'; then
  if systemctl is-active --quiet nginx; then
    $SUDO systemctl reload nginx
  else
    $SUDO systemctl start nginx
  fi
else
  if command -v pgrep >/dev/null 2>&1 && pgrep -x nginx >/dev/null 2>&1; then
    $SUDO "$NGINX_BIN" -s reload
  else
    $SUDO "$NGINX_BIN"
  fi
fi
echo "[deploy] nginx 已重载"

# ---------------------------------------------------------------------------
# ⑤ 网关探活 + 摘要
# ---------------------------------------------------------------------------
probe_code() {  # $1=url $2=Host头（可空）→ HTTP 状态码；无 curl 返回 "---"，连接失败返回 000
  if ! command -v curl >/dev/null 2>&1; then
    echo "---"
    return 0
  fi
  local code ret
  if [ -n "${2:-}" ] && [ "${2:-}" != "_" ]; then
    ret=0
    code="$(curl -s -k -o /dev/null -w '%{http_code}' --max-time 3 -H "Host: ${2:-}" "$1" 2>/dev/null)" || ret=1
  else
    ret=0
    code="$(curl -s -k -o /dev/null -w '%{http_code}' --max-time 3 "$1" 2>/dev/null)" || ret=1
  fi
  # curl 失败时 -w 也会打 000，与兜底叠加会误判；退出码归一
  if [ "$ret" -ne 0 ]; then
    code="000"
  fi
  printf '%s' "$code"
}

probe_body() {  # $1=url $2=Host头（可空）→ 响应正文
  if [ -n "${2:-}" ] && [ "${2:-}" != "_" ]; then
    curl -s -k --max-time 3 -H "Host: ${2:-}" "$1" 2>/dev/null || true
  else
    curl -s -k --max-time 3 "$1" 2>/dev/null || true
  fi
}

if [ -n "$CERT" ]; then
  GW_URL="https://127.0.0.1/"
  SCHEME="https"
else
  GW_URL="http://127.0.0.1/"
  SCHEME="http"
fi
GW_CODE="$(probe_code "$GW_URL" "$DOMAIN")"
if [ "$GW_CODE" = "---" ]; then
  echo "[deploy] 警告：本机无 curl，跳过网关探活（请手动浏览器访问验证）"
elif [ "$GW_CODE" != "200" ]; then
  echo "[deploy] 警告：网关探活返回 HTTP $GW_CODE（非 200）——404 = 站点未被 nginx 加载（include 目录/默认站点抢答），403 = 发布目录权限（检查 $WEB_ROOT 及父目录可读），详见 /var/log/nginx/tvehub-release.error.log"
elif ! printf '%s' "$(probe_body "$GW_URL" "$DOMAIN")" | grep -q 'id="app"'; then
  echo "[deploy] 警告：网关返回 200 但正文不是本站页面——很可能被 nginx 默认站点截走（检查 server_name / 默认站点）"
else
  echo "[deploy] 网关探活 OK（HTTP 200，正文命中站点标记）"
fi
# DOMAIN=_ 时补 localhost 路径探活：浏览器/SSH 隧道访问的 Host 是 localhost，
# 若它被其它 server 块（内置默认站）截走，上面裸 IP 探活是看不出来的
if [ "$DOMAIN" = "_" ] && [ "$GW_CODE" = "200" ]; then
  LOCAL_CODE="$(probe_code "$GW_URL" "localhost")"
  if [ "$LOCAL_CODE" = "200" ] && printf '%s' "$(probe_body "$GW_URL" "localhost")" | grep -q 'id="app"'; then
    echo "[deploy] localhost 探活 OK（SSH 隧道/本机访问路径同样命中本站）"
  else
    echo "[deploy] 警告：Host: localhost 返回 HTTP $LOCAL_CODE 或未命中站点——localhost 名字可能被其它 server 块截走。快修："
    echo "    sed -i 's/server_name localhost;/server_name default-site;/' /etc/nginx/nginx.conf && nginx -t && nginx -s reload"
  fi
fi

if [ "$DOMAIN" = "_" ]; then
  ENTRY="$SCHEME://<服务器IP>/"
else
  ENTRY="$SCHEME://$DOMAIN/"
fi
echo ""
echo "[deploy] 完成 —— 部署摘要"
echo "  站点入口    $ENTRY（浏览器直接访问这里；重跑 ./deploy.sh = 重新构建发布并 reload）"
echo "  站点目录    $WEB_ROOT（由 dist/ 同步；nginx 直接伺服）"
echo "  安装包      $WEB_ROOT/bundle/（源：仓库 bundle/）"
echo "  网关配置    $CONF_PATH（模板：$TPL；改配置后重跑或 nginx -s reload）"
echo "  日志        /var/log/nginx/tvehub-release.access.log（访问） /var/log/nginx/tvehub-release.error.log（错误）"
echo "  防火墙      记得放行 80 与 443；80/443 已被其它站点占用时请停用默认站点或填真实域名"
[ -z "$CERT" ] && echo "  证书        未配置（明文 HTTP）——certbot 签发后带 --cert/--key 重跑即可切 TLS + HTTP/2"
echo ""