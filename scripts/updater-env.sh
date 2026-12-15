#!/usr/bin/env bash
# DeepSeek Harness 更新器共享环境：
#  - 可移植默认配置（/etc/deepseek-harness/auto-updater.conf + 本机覆盖 auto-updater.local.conf）
#  - 自动探测构建用户与路径（不再硬编码具体用户名）
#  - 系统缺少 node/pnpm 时，回退到应用自带运行时（Electron-as-Node + 内置 pnpm）
# 由 auto-updater.sh / build-deb.sh / dsh-updater 以 source 方式加载。

_ENV_FILE="${BASH_SOURCE[0]}"
ENV_SELF_DIR="${ENV_SELF_DIR:-$(cd -- "$(dirname -- "$_ENV_FILE")" && pwd -P)}"

CONF_FILE="/etc/deepseek-harness/auto-updater.conf"
if [ ! -f "$CONF_FILE" ] && [ -f "$ENV_SELF_DIR/auto-updater.conf" ]; then
  CONF_FILE="$ENV_SELF_DIR/auto-updater.conf"
fi
if [ ! -f "$CONF_FILE" ] && [ -f "$ENV_SELF_DIR/auto-updater.conf.default" ]; then
  CONF_FILE="$ENV_SELF_DIR/auto-updater.conf.default"
fi
# 本机专有覆盖文件：不由软件包管理，升级不会覆盖；用于固定本机路径/用户。
LOCAL_CONF="/etc/deepseek-harness/auto-updater.local.conf"

BUILD_USER="${BUILD_USER:-}"
REPO_DIR="${REPO_DIR:-}"
DEB_OUTPUT_DIR="${DEB_OUTPUT_DIR:-}"
UPSTREAM_URL="${UPSTREAM_URL:-https://github.com/deepseek-ai/deepseek-harness.git}"
TRACK_CHANNEL="${TRACK_CHANNEL:-release}"
INSTALL_MODE="${INSTALL_MODE:-defer}"
KEEP_DEB_COUNT="${KEEP_DEB_COUNT:-3}"

if [ -f "$CONF_FILE" ]; then
  # shellcheck disable=SC1090
  source "$CONF_FILE"
fi
if [ -f "$LOCAL_CONF" ]; then
  # shellcheck disable=SC1090
  source "$LOCAL_CONF"
fi

# 自动探测构建用户：优先 sudo/logname 调用者，其次第一个普通用户（UID 1000-65533，优先 /home）。
if [ -z "${BUILD_USER:-}" ]; then
  _dsh_candidate=""
  for _dsh_c in "${SUDO_USER:-}" "${LOGNAME:-}" "$(logname 2>/dev/null || true)" "${USER:-}"; do
    if [ -n "$_dsh_c" ] && [ "$_dsh_c" != "root" ] && getent passwd "$_dsh_c" >/dev/null 2>&1; then
      _dsh_candidate="$_dsh_c"
      break
    fi
  done
  if [ -z "$_dsh_candidate" ]; then
    _dsh_candidate="$(getent passwd | awk -F: '$3 >= 1000 && $3 < 65534 && $6 ~ /^\/home\// { print $1; exit }')"
  fi
  if [ -z "$_dsh_candidate" ]; then
    _dsh_candidate="$(getent passwd | awk -F: '$3 >= 1000 && $3 < 65534 { print $1; exit }')"
  fi
  BUILD_USER="${_dsh_candidate:-$(id -un)}"
  unset _dsh_candidate _dsh_c
fi

BUILD_HOME="$(getent passwd "$BUILD_USER" | cut -d: -f6)"
[ -n "$BUILD_HOME" ] || BUILD_HOME="/root"
BUILD_UID="$(id -u "$BUILD_USER" 2>/dev/null || echo 0)"
[ -n "${REPO_DIR:-}" ] || REPO_DIR="${BUILD_HOME}/.local/share/deepseek-harness/source"
[ -n "${DEB_OUTPUT_DIR:-}" ] || DEB_OUTPUT_DIR="${BUILD_HOME}/.local/share/deepseek-harness/packages"

# 应用自带的 Node/pnpm 运行时（用于未安装 node/pnpm 的机器）。
DSH_APP_DIR="${DSH_APP_DIR:-/opt/DeepSeek Harness}"
DSH_APP_ELECTRON="$DSH_APP_DIR/deepseek-harness"
DSH_APP_PNPM_JS="$DSH_APP_DIR/resources/runtime/primary-runtime/dependencies/pnpm/bin/pnpm.mjs"
DSH_TOOLCHAIN_SHIM_DIR="${DSH_TOOLCHAIN_SHIM_DIR:-}"

_dsh_write_runtime_node_shim() {
  local dir="$1"
  cat > "$dir/node" <<EOF
#!/bin/sh
export ELECTRON_RUN_AS_NODE=1
exec "$DSH_APP_ELECTRON" --expose-internals "\$@"
EOF
  chmod 0755 "$dir/node"
}

_dsh_write_runtime_pnpm_shim() {
  local dir="$1"
  cat > "$dir/pnpm" <<EOF
#!/bin/sh
export ELECTRON_RUN_AS_NODE=1
exec "$DSH_APP_ELECTRON" --expose-internals "$DSH_APP_PNPM_JS" "\$@"
EOF
  chmod 0755 "$dir/pnpm"
}

# 按需创建并启用内置运行时 shim；若系统已有 node/pnpm 则不干预。
dsh_prepare_toolchain_shims() {
  local need_node=0 need_pnpm=0 dir
  # 仓库要求 Node ^24.22.3 || >=26.13.1；系统 Node 过旧时优先使用应用内置 Node 24.22.3。
  if ! command -v node >/dev/null 2>&1; then
    need_node=1
  elif ! node -e 'const v=process.versions.node.split(".").map(Number); process.exit((v[0]===24&&(v[1]>22||(v[1]===22&&v[2]>=3)))||v[0]>=26?0:1)' >/dev/null 2>&1; then
    need_node=1
  fi
  command -v pnpm >/dev/null 2>&1 || need_pnpm=1
  if [ "$need_node" = "0" ] && [ "$need_pnpm" = "0" ]; then
    return 0
  fi
  if [ ! -x "$DSH_APP_ELECTRON" ]; then
    [ "$need_node" = "0" ] || return 0
    [ "$need_pnpm" = "0" ] || return 0
  fi
  if [ -z "${DSH_TOOLCHAIN_SHIM_DIR:-}" ]; then
    dir="$(mktemp -d "${TMPDIR:-/tmp}/dsh-toolchain-XXXXXX")"
    DSH_TOOLCHAIN_SHIM_DIR="$dir"
    export DSH_TOOLCHAIN_SHIM_DIR
  else
    dir="$DSH_TOOLCHAIN_SHIM_DIR"
  fi
  if [ "$need_node" = "1" ] && [ ! -x "$dir/node" ]; then
    _dsh_write_runtime_node_shim "$dir"
  fi
  if [ "$need_pnpm" = "1" ] && [ ! -x "$dir/pnpm" ] && [ -f "$DSH_APP_PNPM_JS" ]; then
    _dsh_write_runtime_pnpm_shim "$dir"
  fi
  case ":$PATH:" in *":$dir:"*) ;; *) export PATH="$dir:$PATH" ;; esac
}

# 强制使用应用内置 pnpm（用于系统 pnpm 版本与仓库 packageManager 不一致时）。
dsh_force_runtime_pnpm() {
  local dir
  [ -f "$DSH_APP_PNPM_JS" ] || return 0
  if [ -z "${DSH_TOOLCHAIN_SHIM_DIR:-}" ]; then
    dir="$(mktemp -d "${TMPDIR:-/tmp}/dsh-toolchain-XXXXXX")"
    DSH_TOOLCHAIN_SHIM_DIR="$dir"
    export DSH_TOOLCHAIN_SHIM_DIR
  else
    dir="$DSH_TOOLCHAIN_SHIM_DIR"
  fi
  _dsh_write_runtime_pnpm_shim "$dir"
  case ":$PATH:" in *":$dir:"*) ;; *) export PATH="$dir:$PATH" ;; esac
}

# 释放可能创建的临时 shim 目录（可安全重复调用）。
dsh_cleanup_toolchain_shims() {
  if [ -n "${DSH_TOOLCHAIN_SHIM_DIR:-}" ] && [ -d "$DSH_TOOLCHAIN_SHIM_DIR" ]; then
    rm -rf "$DSH_TOOLCHAIN_SHIM_DIR"
    DSH_TOOLCHAIN_SHIM_DIR=""
  fi
}

# 读取桌面端“更新通道”选择（设置页写入的 desktop/settings.json），映射到源码跟踪通道：
#   stable  -> release（官方发布标签 dsh-v*）
#   develop -> master（官方 master 最新提交）
#   nightly -> master（夜间构建；与开发通道一致，需在设置页解锁）
dsh_read_desktop_channel() {
  local settings_file="$BUILD_HOME/.config/@deepseek-ai/dsh-desktop/desktop/settings.json"
  [ -f "$settings_file" ] || return 0
  command -v node >/dev/null 2>&1 || return 0
  node -e '
    try {
      const d = JSON.parse(require("node:fs").readFileSync(process.argv[1], "utf8"));
      const c = d && d.updates && d.updates.channel;
      if (c === "stable") process.stdout.write("release");
      else if (c === "develop" || c === "nightly") process.stdout.write("master");
    } catch {}
  ' "$settings_file" 2>/dev/null || true
}

# 把源码跟踪通道写回桌面端设置（保持 UI 与 CLI 一致；仅在 settings.json 已存在时更新）。
dsh_write_desktop_channel() {
  local source_channel="$1"
  local settings_file="$BUILD_HOME/.config/@deepseek-ai/dsh-desktop/desktop/settings.json"
  [ -f "$settings_file" ] || return 0
  command -v node >/dev/null 2>&1 || return 0
  node -e '
    const fs = require("node:fs");
    const file = process.argv[1];
    const sourceChannel = process.argv[2];
    const mapped = sourceChannel === "master" ? "develop" : "stable";
    try {
      const doc = JSON.parse(fs.readFileSync(file, "utf8"));
      doc.updates = { ...(doc.updates || {}), channel: mapped };
      const tmp = file + ".tmp-" + process.pid;
      fs.writeFileSync(tmp, JSON.stringify(doc, null, 2) + "\n");
      fs.renameSync(tmp, file);
    } catch {}
  ' "$settings_file" "$source_channel" 2>/dev/null || true
  if [ "$(id -u)" -eq 0 ]; then
    chown "$BUILD_USER":"$BUILD_USER" "$settings_file" 2>/dev/null || true
  fi
}
