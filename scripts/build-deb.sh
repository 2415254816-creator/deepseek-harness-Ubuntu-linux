#!/usr/bin/env bash
# DeepSeek Harness 自举式官方源码编译与 Debian (.deb) 打包引擎
# 注意：本脚本自动以普通构建用户（BUILD_USER）身份执行源码拉取与编译，并使用 dpkg-deb --root-owner-group 封装。
set -euo pipefail

SELF_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)"
ENV_SELF_DIR="$SELF_DIR"
if [ -f "$SELF_DIR/updater-env.sh" ]; then
  # shellcheck disable=SC1091
  source "$SELF_DIR/updater-env.sh"
else
  echo "[build-deb] 缺少共享环境脚本 updater-env.sh" >&2
  exit 1
fi
trap 'dsh_cleanup_toolchain_shims' EXIT

CHECKOUT_REF=""
CHANNEL_OVERRIDE=""
TAG_LABEL=""
RESULT_FILE=""
SKIP_FETCH="0"

while [ $# -gt 0 ]; do
  case "$1" in
    --checkout)
      CHECKOUT_REF="$2"
      shift 2
      ;;
    --channel)
      CHANNEL_OVERRIDE="$2"
      shift 2
      ;;
    --tag)
      TAG_LABEL="$2"
      shift 2
      ;;
    --result-file)
      RESULT_FILE="$2"
      shift 2
      ;;
    --skip-fetch)
      SKIP_FETCH="1"
      shift
      ;;
    *)
      echo "[build-deb] Unknown option: $1" >&2
      exit 2
      ;;
  esac
done

ACTIVE_CHANNEL="${CHANNEL_OVERRIDE:-$TRACK_CHANNEL}"

# 如果当前是 root，则自动切换到 BUILD_USER 执行整个构建打包过程，避免污染用户仓库与缓存权限
if [ "$(id -u)" -eq 0 ]; then
  ORIG_ARGS=()
  [ -n "$CHECKOUT_REF" ] && ORIG_ARGS+=(--checkout "$CHECKOUT_REF")
  [ -n "$CHANNEL_OVERRIDE" ] && ORIG_ARGS+=(--channel "$CHANNEL_OVERRIDE")
  [ -n "$TAG_LABEL" ] && ORIG_ARGS+=(--tag "$TAG_LABEL")
  [ -n "$RESULT_FILE" ] && ORIG_ARGS+=(--result-file "$RESULT_FILE")
  [ "$SKIP_FETCH" = "1" ] && ORIG_ARGS+=(--skip-fetch)
  exec runuser -u "$BUILD_USER" -- "$0" "${ORIG_ARGS[@]}"
fi

USER_HOME="$(getent passwd "$(id -un)" | cut -d: -f6)"
export HOME="$USER_HOME"
export PATH="$HOME/.local/bin:$HOME/.local/opt/node/bin:$HOME/.local/opt/musl/bin:/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin"
dsh_prepare_toolchain_shims
export GIT_TERMINAL_PROMPT=0

log() {
  printf '[%s] [build-deb] %s\n' "$(date '+%Y-%m-%d %H:%M:%S')" "$*"
}

log "使用构建环境: user=$(id -un) node=$(node -v) pnpm=$(pnpm -v)"
if command -v musl-gcc >/dev/null 2>&1; then
  log "检测到 musl-gcc: $(command -v musl-gcc)"
fi

mkdir -p "$(dirname "$REPO_DIR")" "$DEB_OUTPUT_DIR"

if [ ! -d "$REPO_DIR/.git" ]; then
  log "本地源码仓库不存在，正在克隆官方仓库: $UPSTREAM_URL -> $REPO_DIR"
  git clone "$UPSTREAM_URL" "$REPO_DIR"
fi

cd "$REPO_DIR"

if [ "$SKIP_FETCH" != "1" ]; then
  log "正在从官方 GitHub 同步最新源码与发布标签..."
  git fetch --tags --prune origin
fi

if [ -n "$CHECKOUT_REF" ]; then
  log "切换到目标版本引用: $CHECKOUT_REF"
  # 保持构建目录干净，避免上游更新冲突或残留本地脏标记
  git reset --hard
  if [ "$CHECKOUT_REF" = "origin/master" ] || [ "$CHECKOUT_REF" = "master" ]; then
    git checkout -B master origin/master
  else
    git checkout --detach "$CHECKOUT_REF"
  fi
fi

# 确保工作区无追踪文件修改，使构建元数据 dirty=false
if [ -n "$(git status --porcelain --untracked-files=no)" ]; then
  log "重置已追踪文件的临时改动以保持官方纯净构建标识..."
  git checkout -- .
fi

# 应用 Linux 与 Windows 桌面功能/界面一致性的本地补丁。补丁随本脚本一起安装并随包携带，
# 后续自动更新构建时会在干净的上游源码上重新应用；若上游变更导致补丁失配则安全回退为官方构建。
UPSTREAM_COMMIT="$(git rev-parse HEAD)"
UPSTREAM_TAG="$(git describe --tags --exact-match --match 'dsh-v*' HEAD 2>/dev/null || true)"
PARITY_PATCH="$SELF_DIR/parity-linux.patch"
PARITY_APPLIED="0"
if [ -f "$PARITY_PATCH" ]; then
  log "检查 Linux-Windows 对齐补丁: $PARITY_PATCH"
  if git apply --check "$PARITY_PATCH" 2>/dev/null; then
    git apply "$PARITY_PATCH"
    # 补丁可能包含新增文件（例如 Linux Computer Use bundle）；全部纳入本地提交，
    # 保持构建元数据的 dirty=false 且 commit 能完整代表构建内容。
    git add -A
    git -c user.name="DSH Linux Parity" -c user.email="local@deepseek-harness" commit --no-verify -am "linux parity: Windows-style caption, tray, CLI management, official brand"
    PARITY_APPLIED="1"
    log "已应用对齐补丁（本地提交 $(git rev-parse --short HEAD)，dirty=false）。"
  elif git apply --3way "$PARITY_PATCH" 2>/dev/null; then
    # 上游改动与补丁上下文有偏移但可三方合并时继续，合并结果仍纳入本地提交。
    if [ -n "$(git status --porcelain --untracked-files=no)" ]; then
      git add -A
      git -c user.name="DSH Linux Parity" -c user.email="local@deepseek-harness" commit --no-verify -am "linux parity: Windows-style caption, tray, CLI management, official brand"
      PARITY_APPLIED="1"
      log "对齐补丁经三方合并应用成功（本地提交 $(git rev-parse --short HEAD)）。"
    fi
  else
    git reset --hard HEAD >/dev/null 2>&1 || true
    if [ "${DSH_ALLOW_UNPATCHED:-0}" = "1" ]; then
      log "警告: 对齐补丁无法应用；DSH_ALLOW_UNPATCHED=1 已显式允许按官方源码构建（将丢失 Linux 对齐能力）。"
    else
      echo "[build-deb] 错误: 对齐补丁无法应用到当前上游源码，已中止构建以保留 Linux 对齐能力。" >&2
      echo "[build-deb] 请更新 parity-linux.patch 后重试；紧急情况下可设 DSH_ALLOW_UNPATCHED=1 强制构建官方源码（不推荐）。" >&2
      exit 1
    fi
  fi
fi

COMMIT_FULL="$(git rev-parse HEAD)"
COMMIT_SHORT="$(git rev-parse --short=7 HEAD)"
COMMIT_DATE="$(TZ=UTC git show -s --format='%cd' --date=format-local:'%Y%m%d' HEAD)"
BUILD_STAMP="$(date -u '+%Y%m%d.%H%M%S')"
EXACT_TAG="$(git describe --tags --exact-match --match 'dsh-v*' HEAD 2>/dev/null || true)"
if [ -z "$TAG_LABEL" ] && [ -n "$EXACT_TAG" ]; then
  TAG_LABEL="$EXACT_TAG"
fi

# 激活仓库 package.json 指定的 pnpm 版本
WANTED_PNPM="$(node -p 'const p=require("./package.json").packageManager||""; p.startsWith("pnpm@")?p.slice(5):""')"
if [ -n "$WANTED_PNPM" ] && command -v corepack >/dev/null 2>&1; then
  CURRENT_PNPM="$(pnpm -v 2>/dev/null || true)"
  if [ "$CURRENT_PNPM" != "$WANTED_PNPM" ]; then
    log "通过 Corepack 对齐仓库要求的 pnpm@$WANTED_PNPM..."
    corepack prepare "pnpm@$WANTED_PNPM" --activate || true
  fi
fi
if [ -n "$WANTED_PNPM" ]; then
  CURRENT_PNPM="$(pnpm -v 2>/dev/null || true)"
  if [ "$CURRENT_PNPM" != "$WANTED_PNPM" ] && [ -f "$DSH_APP_PNPM_JS" ]; then
    log "系统 pnpm (${CURRENT_PNPM:-未安装}) 与仓库要求 pnpm@$WANTED_PNPM 不一致，改用应用内置 pnpm..."
    dsh_force_runtime_pnpm
  fi
fi

log "安装与校验工作区依赖 (pnpm install)..."
pnpm install --frozen-lockfile || pnpm install

log "编译全部 Linux x64 原生系统组件 (landlock-run + glibc/musl flock)..."
node native/system/scripts/build.ts
./native/system/packages/linux-x64/bin/landlock-run --probe

log "执行官方桌面全量编译、自包含运行时封装与冒烟校验 (package-target.ts linux-x64 --unsigned --dir)..."
DSH_DESKTOP_OFFICIAL_CLIENT_PROFILE=1 pnpm --filter @deepseek-ai/dsh-desktop exec tsx scripts/package-target.ts linux-x64 --unsigned --dir

UNPACKED_DIR="$REPO_DIR/apps/desktop/.desktop-build/targets/linux-x64/unsigned-artifacts/linux-unpacked"
if [ ! -x "$UNPACKED_DIR/deepseek-harness" ]; then
  echo "[build-deb] 错误: 未找到构建产物 $UNPACKED_DIR/deepseek-harness" >&2
  exit 1
fi

# 确保自编译的最新 landlock-run 和 glibc/musl system.node 同步至解包目录（防御尚未推 npm 的新原生代码）
UNPACKED_NATIVE_DIR="$UNPACKED_DIR/resources/app.asar.unpacked/dsh/node_modules/@deepseek-ai/node-addon-system-linux-x64/bin"
if [ -d "$UNPACKED_NATIVE_DIR" ]; then
  cp -f "$REPO_DIR/native/system/packages/linux-x64/bin/landlock-run" "$UNPACKED_NATIVE_DIR/landlock-run"
  chmod 0755 "$UNPACKED_NATIVE_DIR/landlock-run"
  if [ -d "$UNPACKED_NATIVE_DIR/glibc" ]; then
    cp -f "$REPO_DIR/native/system/packages/linux-x64/bin/glibc/system.node" "$UNPACKED_NATIVE_DIR/glibc/system.node"
  fi
fi

UPSTREAM_VERSION="$(node -p 'require("./apps/desktop/package.json").version')"
# 将 SemVer 预发布连接符 '-' 映射为 Debian 预发布符号 '~'（确保 0.3.0 > 0.3.0~rc.2 > 0.3.0~alpha.1）
DEB_BASE_VERSION="$(node -e '
  const v = process.argv[1];
  const idx = v.indexOf("-");
  process.stdout.write(idx >= 0 ? v.slice(0, idx) + "~" + v.slice(idx + 1) : v);
' "$UPSTREAM_VERSION")"

if [ -n "$EXACT_TAG" ]; then
  DEB_VERSION="$DEB_BASE_VERSION"
else
  # UTC 日期+时间戳保证同一源码/补丁多次构建时 Debian 版本单调递增；
  # （旧格式 +git<date>.<short> 因短哈希字典序不保证时间顺序，仅作历史归档。）
  DEB_VERSION="${DEB_BASE_VERSION}+git${BUILD_STAMP}.${COMMIT_SHORT}"
fi

log "开始封装 Debian 软件包: deepseek-harness_${DEB_VERSION}_amd64.deb (commit: $COMMIT_SHORT)"

STAGE_ROOT="$(mktemp -d "${TMPDIR:-/tmp}/dsh-deb-stage-XXXXXX")"
cleanup() {
  rm -rf "$STAGE_ROOT"
  dsh_cleanup_toolchain_shims
}
trap cleanup EXIT

mkdir -p \
  "$STAGE_ROOT/DEBIAN" \
  "$STAGE_ROOT/opt/DeepSeek Harness" \
  "$STAGE_ROOT/etc/apparmor.d" \
  "$STAGE_ROOT/etc/deepseek-harness" \
  "$STAGE_ROOT/usr/bin" \
  "$STAGE_ROOT/usr/lib/deepseek-harness" \
  "$STAGE_ROOT/usr/lib/deepseek-harness/linux-cua-plugin" \
  "$STAGE_ROOT/usr/share/applications" \
  "$STAGE_ROOT/usr/share/icons/hicolor/scalable/apps" \
  "$STAGE_ROOT/usr/share/icons/hicolor/512x512/apps" \
  "$STAGE_ROOT/lib/systemd/system"

# 1. 拷贝完整自包含应用与运行时
cp -a "$UNPACKED_DIR/." "$STAGE_ROOT/opt/DeepSeek Harness/"
if [ -f "$STAGE_ROOT/opt/DeepSeek Harness/chrome-sandbox" ]; then
  chmod 4755 "$STAGE_ROOT/opt/DeepSeek Harness/chrome-sandbox"
fi
chmod 0755 "$STAGE_ROOT/opt/DeepSeek Harness/deepseek-harness"
if [ -f "$STAGE_ROOT/opt/DeepSeek Harness/resources/runtime/cli/bin/dsh" ]; then
  chmod 0755 "$STAGE_ROOT/opt/DeepSeek Harness/resources/runtime/cli/bin/dsh"
fi

# 1.1 Linux Computer Use 插件（Wayland GNOME；随包携带，由桌面端首次启动时注册到 profile，默认关闭）
LINUX_CUA_SRC="$SELF_DIR/linux-cua-plugin"
[ -d "$LINUX_CUA_SRC/server" ] || LINUX_CUA_SRC="/usr/lib/deepseek-harness/linux-cua-plugin"
if [ -d "$LINUX_CUA_SRC/server" ]; then
  cp -a "$LINUX_CUA_SRC/." "$STAGE_ROOT/usr/lib/deepseek-harness/linux-cua-plugin/"
  find "$STAGE_ROOT/usr/lib/deepseek-harness/linux-cua-plugin" -type d -exec chmod 0755 {} +
  find "$STAGE_ROOT/usr/lib/deepseek-harness/linux-cua-plugin" -type f -exec chmod 0644 {} +
  chmod 0755 "$STAGE_ROOT/usr/lib/deepseek-harness/linux-cua-plugin/linux-computer-use-prep.sh"
  rm -rf "$STAGE_ROOT/usr/lib/deepseek-harness/linux-cua-plugin/server/__pycache__"
fi

# 2. 写入构建溯源元数据供自动更新器精确比对
BUILT_AT="$(date -u '+%Y-%m-%dT%H:%M:%SZ')"
cat > "$STAGE_ROOT/opt/DeepSeek Harness/build-info.json" <<EOF
{
  "version": "${UPSTREAM_VERSION}",
  "debVersion": "${DEB_VERSION}",
  "commit": "${COMMIT_FULL}",
  "shortCommit": "${COMMIT_SHORT}",
  "tag": "${TAG_LABEL}",
  "upstreamCommit": "${UPSTREAM_COMMIT}",
  "upstreamTag": "${UPSTREAM_TAG}",
  "channel": "${ACTIVE_CHANNEL}",
  "builtAt": "${BUILT_AT}"
}
EOF
chmod 0644 "$STAGE_ROOT/opt/DeepSeek Harness/build-info.json"

# 3. 写入 AppArmor userns 沙箱授权配置
cat > "$STAGE_ROOT/etc/apparmor.d/deepseek-harness" <<'EOF'
abi <abi/4.0>,
include <tunables/global>

profile "deepseek-harness" "/opt/DeepSeek Harness/deepseek-harness" flags=(unconfined) {
  userns,

  # Site-specific additions and overrides. See local/README for details.
  include if exists <local/deepseek-harness>
}
EOF
chmod 0644 "$STAGE_ROOT/etc/apparmor.d/deepseek-harness"

# 4. 写入桌面图标与 GNOME/Wayland .desktop 启动器
cp -f "$REPO_DIR/apps/desktop/resources/icon.svg" "$STAGE_ROOT/usr/share/icons/hicolor/scalable/apps/deepseek-harness.svg"
cp -f "$REPO_DIR/apps/desktop/resources/icon-windows.png" "$STAGE_ROOT/usr/share/icons/hicolor/512x512/apps/deepseek-harness.png"
chmod 0644 \
  "$STAGE_ROOT/usr/share/icons/hicolor/scalable/apps/deepseek-harness.svg" \
  "$STAGE_ROOT/usr/share/icons/hicolor/512x512/apps/deepseek-harness.png"

cat > "$STAGE_ROOT/usr/share/applications/deepseek-harness.desktop" <<'EOF'
[Desktop Entry]
Name=DeepSeek Harness
Name[zh_CN]=DeepSeek Harness
Comment=Open-source AI agent harness powered by Cordis
Comment[zh_CN]=基于插件化架构的 DeepSeek 官方开源智能体工作台
Exec="/opt/DeepSeek Harness/deepseek-harness" %U
Terminal=false
Type=Application
Icon=deepseek-harness
StartupWMClass=deepseek-harness
X-GNOME-UsesNotifications=true
Categories=Development;IDE;Utility;
MimeType=x-scheme-handler/dsh;
Keywords=deepseek;dsh;ai;agent;coding;harness;
EOF
chmod 0644 "$STAGE_ROOT/usr/share/applications/deepseek-harness.desktop"

# 5. 自举打包自动更新编译系统组件（确保每次自我更新生成的 .deb 依然内置完整自动更新系统）
locate_asset() {
  local name="$1"
  local fallback="$2"
  if [ -f "$SELF_DIR/$name" ]; then
    printf '%s' "$SELF_DIR/$name"
  elif [ -n "$fallback" ] && [ -f "$fallback" ]; then
    printf '%s' "$fallback"
  else
    echo "[build-deb] 缺少自举组件文件: $name" >&2
    exit 1
  fi
}

SRC_BUILD_DEB="$(locate_asset "build-deb.sh" "/usr/lib/deepseek-harness/build-deb.sh")"
SRC_AUTO_UPDATER="$(locate_asset "auto-updater.sh" "/usr/lib/deepseek-harness/auto-updater.sh")"
SRC_UPDATER_ENV="$(locate_asset "updater-env.sh" "/usr/lib/deepseek-harness/updater-env.sh")"
SRC_RESOLVE_MJS="$(locate_asset "resolve-upstream.mjs" "/usr/lib/deepseek-harness/resolve-upstream.mjs")"
SRC_CLI_UPDATER="$(locate_asset "dsh-updater" "/usr/bin/dsh-updater")"
SRC_SERVICE="$(locate_asset "deepseek-harness-updater.service" "/lib/systemd/system/deepseek-harness-updater.service")"
SRC_TIMER="$(locate_asset "deepseek-harness-updater.timer" "/lib/systemd/system/deepseek-harness-updater.timer")"
if [ -f "$SELF_DIR/parity-linux.patch" ]; then
  SRC_PARITY_PATCH="$SELF_DIR/parity-linux.patch"
elif [ -f "/usr/lib/deepseek-harness/parity-linux.patch" ]; then
  SRC_PARITY_PATCH="/usr/lib/deepseek-harness/parity-linux.patch"
else
  SRC_PARITY_PATCH=""
fi
if [ -f "$SELF_DIR/auto-updater.conf.default" ]; then
  SRC_CONF="$SELF_DIR/auto-updater.conf.default"
elif [ -f "$SELF_DIR/auto-updater.conf" ]; then
  SRC_CONF="$SELF_DIR/auto-updater.conf"
else
  SRC_CONF="/etc/deepseek-harness/auto-updater.conf"
fi

cp -f "$SRC_BUILD_DEB" "$STAGE_ROOT/usr/lib/deepseek-harness/build-deb.sh"
cp -f "$SRC_AUTO_UPDATER" "$STAGE_ROOT/usr/lib/deepseek-harness/auto-updater.sh"
cp -f "$SRC_UPDATER_ENV" "$STAGE_ROOT/usr/lib/deepseek-harness/updater-env.sh"
cp -f "$SRC_RESOLVE_MJS" "$STAGE_ROOT/usr/lib/deepseek-harness/resolve-upstream.mjs"
cp -f "$SRC_CLI_UPDATER" "$STAGE_ROOT/usr/lib/deepseek-harness/dsh-updater"
cp -f "$SRC_CLI_UPDATER" "$STAGE_ROOT/usr/bin/dsh-updater"
cp -f "$SRC_CONF" "$STAGE_ROOT/usr/lib/deepseek-harness/auto-updater.conf.default"
cp -f "$SRC_CONF" "$STAGE_ROOT/etc/deepseek-harness/auto-updater.conf"
cp -f "$SRC_SERVICE" "$STAGE_ROOT/usr/lib/deepseek-harness/deepseek-harness-updater.service"
cp -f "$SRC_SERVICE" "$STAGE_ROOT/lib/systemd/system/deepseek-harness-updater.service"
cp -f "$SRC_TIMER" "$STAGE_ROOT/usr/lib/deepseek-harness/deepseek-harness-updater.timer"
cp -f "$SRC_TIMER" "$STAGE_ROOT/lib/systemd/system/deepseek-harness-updater.timer"
if [ -n "$SRC_PARITY_PATCH" ] && [ -f "$SRC_PARITY_PATCH" ]; then
  cp -f "$SRC_PARITY_PATCH" "$STAGE_ROOT/usr/lib/deepseek-harness/parity-linux.patch"
  chmod 0644 "$STAGE_ROOT/usr/lib/deepseek-harness/parity-linux.patch"
fi

chmod 0755 \
  "$STAGE_ROOT/usr/lib/deepseek-harness/build-deb.sh" \
  "$STAGE_ROOT/usr/lib/deepseek-harness/auto-updater.sh" \
  "$STAGE_ROOT/usr/lib/deepseek-harness/resolve-upstream.mjs" \
  "$STAGE_ROOT/usr/lib/deepseek-harness/dsh-updater" \
  "$STAGE_ROOT/usr/bin/dsh-updater"
chmod 0644 \
  "$STAGE_ROOT/usr/lib/deepseek-harness/updater-env.sh" \
  "$STAGE_ROOT/usr/lib/deepseek-harness/auto-updater.conf.default" \
  "$STAGE_ROOT/etc/deepseek-harness/auto-updater.conf" \
  "$STAGE_ROOT/usr/lib/deepseek-harness/deepseek-harness-updater.service" \
  "$STAGE_ROOT/lib/systemd/system/deepseek-harness-updater.service" \
  "$STAGE_ROOT/usr/lib/deepseek-harness/deepseek-harness-updater.timer" \
  "$STAGE_ROOT/lib/systemd/system/deepseek-harness-updater.timer"

# 6. 生成 DEBIAN 控制与维护脚本
INSTALLED_KB="$(du -sk "$STAGE_ROOT" | awk '{print $1}')"

cat > "$STAGE_ROOT/DEBIAN/conffiles" <<'EOF'
/etc/deepseek-harness/auto-updater.conf
/etc/apparmor.d/deepseek-harness
EOF
chmod 0644 "$STAGE_ROOT/DEBIAN/conffiles"

cat > "$STAGE_ROOT/DEBIAN/control" <<EOF
Package: deepseek-harness
Version: ${DEB_VERSION}
Section: devel
Priority: optional
Architecture: amd64
Installed-Size: ${INSTALLED_KB}
Depends: libgtk-3-0t64 | libgtk-3-0, libnotify4, libnotify-bin, libnss3, libxss1, libxtst6, xdg-utils, libatspi2.0-0t64 | libatspi2.0-0, libdrm2, libgbm1, libasound2t64 | libasound2, git, zenity, libsecret-1-0, desktop-file-utils, libglib2.0-bin, libayatana-appindicator3-1 | libappindicator3-1, python3, python3-gi, gir1.2-atspi-2.0, gir1.2-gdkpixbuf-2.0, at-spi2-core, wl-clipboard, ydotool, acl, xdotool, bubblewrap, poppler-utils
Recommends: build-essential, musl-tools, gnome-keyring, fonts-noto-cjk, gstreamer1.0-pipewire, gir1.2-secret-1, xdg-desktop-portal, xdg-desktop-portal-gtk
Maintainer: Local Auto-Builder <local@deepseek-harness>
Homepage: https://github.com/deepseek-ai/deepseek-harness
Description: DeepSeek Harness desktop & CLI with self-hosted GitHub auto-build updater
 Open-source agent harness developed by DeepSeek AI on the Cordis plugin
 architecture. Includes the native Electron desktop shell, standalone dsh CLI,
 bundled Python/Office/Node/pnpm runtime, Landlock & flock native modules,
 and an integrated systemd auto-fetch/compile/update engine (dsh-updater).
EOF
chmod 0644 "$STAGE_ROOT/DEBIAN/control"

cat > "$STAGE_ROOT/DEBIAN/postinst" <<'EOF'
#!/bin/bash
set -e

# 1. 确保 Chromium SUID 沙箱权限完整
if [ -f '/opt/DeepSeek Harness/chrome-sandbox' ]; then
  chown root:root '/opt/DeepSeek Harness/chrome-sandbox'
  chmod 4755 '/opt/DeepSeek Harness/chrome-sandbox'
fi

# 2. 注册系统全局桌面命令 deepseek-harness 与 CLI 命令 dsh
if command -v update-alternatives >/dev/null 2>&1; then
  update-alternatives --install /usr/bin/deepseek-harness deepseek-harness '/opt/DeepSeek Harness/deepseek-harness' 100
else
  ln -sfn '/opt/DeepSeek Harness/deepseek-harness' /usr/bin/deepseek-harness
fi

# Windows 风格：软件包不预装全局 dsh 命令；由“应用 → 管理 dsh 命令…”按用户安装到
# ~/.local/bin/dsh（可通过菜单随时移除）。清理旧版本包留下的全局符号链接。
if [ -L /usr/bin/dsh ] && [ "$(readlink /usr/bin/dsh)" = '/opt/DeepSeek Harness/resources/runtime/cli/bin/dsh' ]; then
  rm -f /usr/bin/dsh
fi

# 3. 创建自动更新状态目录
mkdir -p /var/lib/deepseek-harness
chmod 0755 /var/lib/deepseek-harness

# 4. 加载 AppArmor userns 策略
APPARMOR_PROFILE='/etc/apparmor.d/deepseek-harness'
if [ -f "$APPARMOR_PROFILE" ] && command -v apparmor_status >/dev/null 2>&1; then
  if apparmor_status --enabled >/dev/null 2>&1; then
    if ! { [ -x /usr/bin/ischroot ] && /usr/bin/ischroot; } && command -v apparmor_parser >/dev/null 2>&1; then
      apparmor_parser -r -T -W "$APPARMOR_PROFILE" || true
    fi
  fi
fi

# 5. 更新桌面启动器与图标缓存
if command -v update-desktop-database >/dev/null 2>&1; then
  update-desktop-database -q /usr/share/applications || true
fi
if command -v gtk-update-icon-cache >/dev/null 2>&1; then
  gtk-update-icon-cache -q -t -f /usr/share/icons/hicolor || true
fi

# 5.1 注册 dsh:// 协议为系统级默认处理器（任何用户均可通过浏览器/外链唤起应用）
MIMEAPPS='/etc/xdg/mimeapps.list'
if [ -f /usr/share/applications/deepseek-harness.desktop ]; then
  mkdir -p /etc/xdg
  if [ ! -f "$MIMEAPPS" ]; then
    printf '[Default Applications]\nx-scheme-handler/dsh=deepseek-harness.desktop\n' > "$MIMEAPPS"
  elif ! grep -q '^x-scheme-handler/dsh=' "$MIMEAPPS"; then
    if grep -q '^\[Default Applications\]' "$MIMEAPPS"; then
      awk 'BEGIN{done=0} /^\[Default Applications\]/{print; if(!done){print "x-scheme-handler/dsh=deepseek-harness.desktop"; done=1}; next} {print}' "$MIMEAPPS" > "$MIMEAPPS.tmp" && mv "$MIMEAPPS.tmp" "$MIMEAPPS"
    else
      printf '\n[Default Applications]\nx-scheme-handler/dsh=deepseek-harness.desktop\n' >> "$MIMEAPPS"
    fi
  fi
  chmod 0644 "$MIMEAPPS"
fi

# 5.2 Linux Computer Use (Wayland GNOME) 运行环境准备：
#     - /dev/uinput 的 uaccess ACL（输入注入的主路径）与 input 组
#     - 固定路径 MCP 启动器（应用内启用“Ubuntu 桌面自动化 (Computer Use)”后即可用）
if [ -f '/usr/lib/deepseek-harness/linux-cua-plugin/server/linux_desktop_mcp.py' ]; then
  install -d -m 0755 /usr/local/bin
  cat > /usr/local/bin/dsh-linux-desktop-mcp <<'LAUNCH'
#!/bin/sh
# DeepSeek Harness Linux Computer Use MCP launcher.
# Prefer the copy synced by the bundle; fall back to the package copy so the
# bridge also works before the plugin has been enabled once.
DIR="${DSH_LINUX_CU_DIR:-$HOME/.local/share/dsh-linux-computer-use}"
if [ -f "$DIR/linux_desktop_mcp.py" ]; then
  exec /usr/bin/python3 -u "$DIR/linux_desktop_mcp.py" "$@"
fi
exec /usr/bin/python3 -u /usr/lib/deepseek-harness/linux-cua-plugin/server/linux_desktop_mcp.py "$@"
LAUNCH
  chmod 0755 /usr/local/bin/dsh-linux-desktop-mcp

  getent group input >/dev/null 2>&1 || groupadd --system input
  cat > /etc/udev/rules.d/60-uinput.rules <<'RULE'
# Give the active desktop user access to /dev/uinput for local Computer Use.
KERNEL=="uinput", SUBSYSTEM=="misc", GROUP="input", MODE="0660", TAG+="uaccess", OPTIONS+="watch"
RULE
  chmod 0644 /etc/udev/rules.d/60-uinput.rules
  modprobe uinput 2>/dev/null || true
  if command -v udevadm >/dev/null 2>&1; then
    udevadm control --reload-rules 2>/dev/null || true
    udevadm trigger --name-match=uinput 2>/dev/null || true
  fi
  CUA_TARGET_USER="${SUDO_USER:-}"
  if [ -z "$CUA_TARGET_USER" ] || [ "$CUA_TARGET_USER" = "root" ] || ! getent passwd "$CUA_TARGET_USER" >/dev/null 2>&1; then
    CUA_TARGET_USER="$(getent passwd | awk -F: '$3 >= 1000 && $3 < 65534 && $6 ~ /^\/home\// { print $1; exit }')"
  fi
  if [ -n "$CUA_TARGET_USER" ] && getent passwd "$CUA_TARGET_USER" >/dev/null 2>&1; then
    usermod -aG input "$CUA_TARGET_USER" 2>/dev/null || true
    if [ -c /dev/uinput ]; then
      chgrp input /dev/uinput 2>/dev/null || true
      chmod 0660 /dev/uinput 2>/dev/null || true
      if command -v setfacl >/dev/null 2>&1; then
        setfacl -m "u:${CUA_TARGET_USER}:rw" /dev/uinput 2>/dev/null || true
      fi
    fi
  fi
fi

# 6. 启用并激活自动编译更新 systemd timer
if [ -d /run/systemd/system ] && command -v systemctl >/dev/null 2>&1; then
  systemctl daemon-reload || true
  systemctl enable --now deepseek-harness-updater.timer >/dev/null 2>&1 || true
fi

exit 0
EOF
chmod 0755 "$STAGE_ROOT/DEBIAN/postinst"

cat > "$STAGE_ROOT/DEBIAN/postrm" <<'EOF'
#!/bin/bash
set -e

case "$1" in
  remove|purge)
    if command -v update-alternatives >/dev/null 2>&1; then
      update-alternatives --remove deepseek-harness '/opt/DeepSeek Harness/deepseek-harness' || true
    else
      rm -f /usr/bin/deepseek-harness
    fi

    if [ -L /usr/bin/dsh ] && [ "$(readlink /usr/bin/dsh)" = '/opt/DeepSeek Harness/resources/runtime/cli/bin/dsh' ]; then
      rm -f /usr/bin/dsh
    fi
    # 清理“管理 dsh 命令…”写入各用户的用户级启动器（仅删除指向本包 CLI 的链接与所有权记录）
    for _home in /home/*; do
      [ -d "$_home/.local/bin" ] || continue
      if [ -L "$_home/.local/bin/dsh" ] && [ "$(readlink "$_home/.local/bin/dsh")" = '/opt/DeepSeek Harness/resources/runtime/cli/bin/dsh' ]; then
        rm -f "$_home/.local/bin/dsh"
      fi
      rm -f "$_home/.local/bin/.dsh-desktop-command.json"
    done

    if [ -d /run/systemd/system ] && command -v systemctl >/dev/null 2>&1; then
      systemctl disable --now deepseek-harness-updater.timer >/dev/null 2>&1 || true
      systemctl daemon-reload || true
    fi

    APPARMOR_PROFILE='/etc/apparmor.d/deepseek-harness'
    if [ "$1" = "purge" ] && [ -f "$APPARMOR_PROFILE" ]; then
      if command -v apparmor_status >/dev/null 2>&1 && apparmor_status --enabled >/dev/null 2>&1; then
        if ! { [ -x /usr/bin/ischroot ] && /usr/bin/ischroot; } && command -v apparmor_parser >/dev/null 2>&1; then
          apparmor_parser --remove "$APPARMOR_PROFILE" || true
        fi
      fi
      rm -f "$APPARMOR_PROFILE"
    fi

    if [ "$1" = "purge" ]; then
      rm -rf /var/lib/deepseek-harness /etc/deepseek-harness
    fi

    if command -v update-desktop-database >/dev/null 2>&1; then
      update-desktop-database -q /usr/share/applications || true
    fi

    MIMEAPPS='/etc/xdg/mimeapps.list'
    if [ -f "$MIMEAPPS" ] && grep -q '^x-scheme-handler/dsh=deepseek-harness\.desktop$' "$MIMEAPPS"; then
      sed -i '/^x-scheme-handler\/dsh=deepseek-harness\.desktop$/d' "$MIMEAPPS" || true
    fi

    # Linux Computer Use 安装项清理（保留用户目录内的同步副本与数据）
    if [ -f /etc/udev/rules.d/60-uinput.rules ]; then
      rm -f /etc/udev/rules.d/60-uinput.rules
      if command -v udevadm >/dev/null 2>&1; then
        udevadm control --reload-rules 2>/dev/null || true
      fi
    fi
    rm -f /usr/local/bin/dsh-linux-desktop-mcp
    ;;
  upgrade|failed-upgrade|abort-install|abort-upgrade|disappear)
    # 升级期间保持符号链接、AppArmor 与 systemd 定时器完整，交由新包 postinst 平滑接管
    ;;
esac

exit 0
EOF
chmod 0755 "$STAGE_ROOT/DEBIAN/postrm"

DEB_FILENAME="deepseek-harness_${DEB_VERSION}_amd64.deb"
DEB_PATH="$DEB_OUTPUT_DIR/$DEB_FILENAME"
TMP_DEB_PATH="${DEB_PATH}.building"

rm -f "$TMP_DEB_PATH"
dpkg-deb --build --root-owner-group -Zxz "$STAGE_ROOT" "$TMP_DEB_PATH"
mv -f "$TMP_DEB_PATH" "$DEB_PATH"
ln -sfn "$DEB_FILENAME" "$DEB_OUTPUT_DIR/deepseek-harness_latest_amd64.deb"

# 自动清理超出保留数量的历史 .deb 包
if [[ "$KEEP_DEB_COUNT" =~ ^[0-9]+$ ]] && [ "$KEEP_DEB_COUNT" -gt 0 ]; then
  mapfile -t OLD_DEBS < <(ls -1t "$DEB_OUTPUT_DIR"/deepseek-harness_*_amd64.deb 2>/dev/null | grep -v '_latest_amd64\.deb$' | tail -n +$((KEEP_DEB_COUNT + 1)) || true)
  for old in "${OLD_DEBS[@]}"; do
    [ -n "$old" ] && rm -f "$old" && log "已自动清理旧历史安装包: $(basename "$old")"
  done
fi

if [ -n "$RESULT_FILE" ]; then
  printf '%s\n' "$DEB_PATH" > "$RESULT_FILE"
fi

log "打包成功: $DEB_PATH ($(du -h "$DEB_PATH" | awk '{print $1}'))"
