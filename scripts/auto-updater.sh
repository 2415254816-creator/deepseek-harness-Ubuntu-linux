#!/usr/bin/env bash
# DeepSeek Harness 自动检测、下载、源码编译打包与无损升级守护引擎
set -euo pipefail

SELF_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)"
ENV_SELF_DIR="$SELF_DIR"
if [ -f "$SELF_DIR/updater-env.sh" ]; then
  # shellcheck disable=SC1091
  source "$SELF_DIR/updater-env.sh"
else
  echo "[dsh-updater] 缺少共享环境脚本 updater-env.sh" >&2
  exit 1
fi
trap 'dsh_cleanup_toolchain_shims' EXIT

FORCE_BUILD="0"
APPLY_NOW="0"
CHECK_ONLY="0"
SCHEDULED="0"
CHANNEL_ARG=""

while [ $# -gt 0 ]; do
  case "$1" in
    --force)
      FORCE_BUILD="1"
      shift
      ;;
    --apply-now)
      APPLY_NOW="1"
      shift
      ;;
    --check-only)
      CHECK_ONLY="1"
      shift
      ;;
    --scheduled)
      SCHEDULED="1"
      shift
      ;;
    --channel)
      CHANNEL_ARG="$2"
      shift 2
      ;;
    *)
      echo "[auto-updater] Unknown option: $1" >&2
      exit 2
      ;;
  esac
done

ACTIVE_CHANNEL="${CHANNEL_ARG:-$TRACK_CHANNEL}"
export PATH="$BUILD_HOME/.local/bin:$BUILD_HOME/.local/opt/node/bin:/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin"
dsh_prepare_toolchain_shims
# 桌面端设置页选择的“更新通道”优先于配置文件默认值（未指定 --channel 时生效）。
if [ -z "$CHANNEL_ARG" ]; then
  UI_TRACK_CHANNEL="$(dsh_read_desktop_channel || true)"
  if [ -n "$UI_TRACK_CHANNEL" ]; then
    ACTIVE_CHANNEL="$UI_TRACK_CHANNEL"
  fi
fi

STATE_DIR="/var/lib/deepseek-harness"
PENDING_FILE="$STATE_DIR/pending-deb.txt"
LOCK_FILE="/tmp/deepseek-harness-auto-updater.lock"

log() {
  printf '[%s] [dsh-updater] %s\n' "$(date '+%Y-%m-%d %H:%M:%S')" "$*"
}

notify_desktop() {
  local title="$1"
  local body="$2"
  if [ -S "/run/user/${BUILD_UID}/bus" ] && command -v notify-send >/dev/null 2>&1; then
    runuser -u "$BUILD_USER" -- env \
      DBUS_SESSION_BUS_ADDRESS="unix:path=/run/user/${BUILD_UID}/bus" \
      notify-send -a "DeepSeek Harness Updater" -i deepseek-harness "$title" "$body" >/dev/null 2>&1 9>&- || true
  fi
}

is_desktop_running() {
  pgrep -f "^/opt/DeepSeek Harness/deepseek-harness( |$)" >/dev/null 2>&1
}

# 更新前结束桌面端：先只对主进程发 TERM；若 2 秒内未退出（例如有任务确认框），
# 再整体 SIGKILL（SIGKILL 不会触发 apport 18 秒的崩溃转储，避免重启竞态），
# 最后等待所有 /opt 进程真正消失，杜绝“旧实例仍持有单实例锁”导致重启失败。
stop_desktop_app() {
  local main_pattern="^${DSH_APP_ELECTRON}( --updated)?\$"
  local any_pattern="^${DSH_APP_ELECTRON}( |\$)"
  if pgrep -f "$main_pattern" >/dev/null 2>&1; then
    pkill -TERM -f "$main_pattern" 2>/dev/null || true
  else
    pkill -TERM -f "$any_pattern" 2>/dev/null || true
  fi
  sleep 2
  if pgrep -f "$any_pattern" >/dev/null 2>&1; then
    log "桌面应用未在 2 秒内自行退出，发送 SIGKILL 以继续更新..."
    pkill -KILL -f "$any_pattern" 2>/dev/null || true
  fi
  local waited=0
  while pgrep -f "$any_pattern" >/dev/null 2>&1 && [ "$waited" -lt 20 ]; do
    sleep 1
    waited=$((waited + 1))
  done
  # 给旧进程退出、单实例锁与 Electron userData 文件句柄释放留出余量。
  sleep 1
}

restore_repo_sandbox_suid() {
  if [ "$(id -u)" -eq 0 ] && [ -d "$REPO_DIR/node_modules/.pnpm" ]; then
    while IFS= read -r -d '' sb; do
      chown root:root "$sb" 2>/dev/null || true
      chmod 4755 "$sb" 2>/dev/null || true
    done < <(find "$REPO_DIR/node_modules/.pnpm" -maxdepth 5 -path '*/electron/dist/chrome-sandbox' -print0 2>/dev/null || true)
  fi
}

# Windows 更新完成会自动重启应用；Linux 在 --apply-now 安装后同样拉起新版本。
relaunch_desktop() {
  local uid="$BUILD_UID" home runtime_dir wayland display
  home="$(getent passwd "$BUILD_USER" | cut -d: -f6)"
  runtime_dir="${XDG_RUNTIME_DIR:-/run/user/${uid}}"
  wayland="${WAYLAND_DISPLAY:-wayland-0}"
  display="${DISPLAY:-:0}"
  if [ ! -x "$DSH_APP_ELECTRON" ]; then
    return 0
  fi
  launch_once() {
    # 9>&-: never leak the updater's flock fd 9 into the long-lived desktop app,
    # otherwise the app keeps holding the update lock and every later update skips.
    runuser -u "$BUILD_USER" -- env -u ELECTRON_RUN_AS_NODE \
      HOME="$home" XDG_RUNTIME_DIR="$runtime_dir" \
      DBUS_SESSION_BUS_ADDRESS="unix:path=${runtime_dir}/bus" \
      XDG_SESSION_TYPE="${XDG_SESSION_TYPE:-wayland}" \
      XDG_CURRENT_DESKTOP="${XDG_CURRENT_DESKTOP:-ubuntu:GNOME}" \
      WAYLAND_DISPLAY="$wayland" DISPLAY="$display" \
      setsid "$DSH_APP_ELECTRON" --updated >/dev/null 2>&1 9>&- &
  }
  log "正在重新启动 DeepSeek Harness 桌面应用..."
  launch_once
  disown 2>/dev/null || true
  sleep 4
  if ! pgrep -f "^${DSH_APP_ELECTRON}( |\$)" >/dev/null 2>&1 && [ "$APPLY_NOW" = "1" ]; then
    log "首次重启未检测到进程，2 秒后重试一次..."
    sleep 2
    launch_once
    disown 2>/dev/null || true
    sleep 3
  fi
  if pgrep -f "^${DSH_APP_ELECTRON}( |\$)" >/dev/null 2>&1; then
    log "桌面应用已重新启动。"
  else
    log "警告: 未检测到重新启动的桌面应用进程，请手动启动 DeepSeek Harness。"
  fi
}

install_deb_package() {
  local deb_path="$1"
  if [ ! -f "$deb_path" ]; then
    log "错误: 待安装的 deb 文件不存在: $deb_path"
    return 1
  fi
  if [ "$APPLY_NOW" = "1" ] && is_desktop_running; then
    log "收到 --apply-now，正在关闭运行中的 DeepSeek Harness 桌面进程以应用更新..."
    stop_desktop_app
  fi
  log "正在安装新版本软件包: $deb_path"
  DEBIAN_FRONTEND=noninteractive apt-get install -y --allow-downgrades "$deb_path" || dpkg -i "$deb_path"
  mkdir -p "$STATE_DIR"
  rm -f "$PENDING_FILE"
  rm -f "$STATE_DIR/pending-commit.txt"
  local new_ver
  new_ver="$(node -p 'try{require("/opt/DeepSeek Harness/build-info.json").debVersion}catch{""}' 2>/dev/null || basename "$deb_path")"
  log "系统已成功更新至 DeepSeek Harness ${new_ver}！"
  notify_desktop "DeepSeek Harness 更新完成" "已自动编译并升级至最新版本 ${new_ver}"
  if [ "$APPLY_NOW" = "1" ]; then
    # Release our lock before spawning the long-lived app (plus 9>&- on the child).
    exec 9>&- 2>/dev/null || true
    relaunch_desktop
  fi
}

if [ "$CHECK_ONLY" = "1" ]; then
  node "$SELF_DIR/resolve-upstream.mjs" --upstream "$UPSTREAM_URL" --channel "$ACTIVE_CHANNEL"
  exit 0
fi

if [ "$(id -u)" -ne 0 ]; then
  echo "[dsh-updater] 执行自动编译与系统安装需要 root 权限，请通过 sudo dsh-updater 运行。" >&2
  exit 1
fi

mkdir -p "$STATE_DIR"

# 旧版本曾把更新锁的 fd 9 泄漏给重启后的桌面应用；若锁只被 /opt 桌面进程持有，
# 视为陈旧泄漏锁并清理锁文件（不影响真正并发的更新/编译任务）。
lock_held_only_by_desktop_app() {
  local lock_real holders=0 pid link cmd
  lock_real="$(readlink -f "$LOCK_FILE" 2>/dev/null || echo "$LOCK_FILE")"
  for link in /proc/[0-9]*/fd/*; do
    [ "$(readlink "$link" 2>/dev/null || true)" = "$lock_real" ] || continue
    pid="${link#/proc/}"; pid="${pid%%/*}"
    cmd="$(tr '\0' ' ' < "/proc/$pid/cmdline" 2>/dev/null || true)"
    case "$cmd" in
      "$DSH_APP_ELECTRON"*) holders=$((holders + 1)) ;;
      *) return 1 ;;
    esac
  done
  [ "$holders" -gt 0 ]
}

# 防止多个定时任务或手动更新并发冲突
exec 9>"$LOCK_FILE"
if ! flock -n 9; then
  if lock_held_only_by_desktop_app; then
    log "检测到旧版桌面进程泄漏持有的更新锁，清理陈旧锁文件后继续..."
    rm -f "$LOCK_FILE"
    exec 9>"$LOCK_FILE"
  fi
  if ! flock -n 9; then
    log "检测到另一个 DeepSeek Harness 更新/编译任务正在运行，本次跳过。"
    exit 0
  fi
fi

# 1. 检查是否有上次已编译完成、等待桌面端退出后安装的 pending.deb
if [ -f "$PENDING_FILE" ]; then
  PENDING_DEB="$(head -n 1 "$PENDING_FILE" | tr -d '\r\n')"
  if [ -n "$PENDING_DEB" ] && [ -f "$PENDING_DEB" ]; then
    if [ "$APPLY_NOW" = "1" ] || ! is_desktop_running; then
      log "检测到待安装的新版本包且条件已满足，开始自动安装: $PENDING_DEB"
      install_deb_package "$PENDING_DEB"
      if [ "$APPLY_NOW" = "1" ] && [ "$FORCE_BUILD" = "0" ]; then
        exit 0
      fi
    else
      log "存在已编译就绪的待安装包 ($(basename "$PENDING_DEB"))，当前桌面端正在运行，将继续等待应用关闭后安装。"
    fi
  else
    rm -f "$PENDING_FILE"
  fi
fi

# 2. 联网探测 GitHub 官方上游版本
log "正在检查官方 GitHub 仓库更新 (channel=$ACTIVE_CHANNEL, url=$UPSTREAM_URL)..."
STATUS_JSON="$(node "$SELF_DIR/resolve-upstream.mjs" --upstream "$UPSTREAM_URL" --channel "$ACTIVE_CHANNEL")"

UPDATE_AVAILABLE="$(node -e 'const s=JSON.parse(process.argv[1]); process.stdout.write(String(s.updateAvailable))' "$STATUS_JSON")"
TARGET_REF="$(node -e 'const s=JSON.parse(process.argv[1]); process.stdout.write(s.targetRef||"")' "$STATUS_JSON")"
TARGET_TAG="$(node -e 'const s=JSON.parse(process.argv[1]); process.stdout.write(s.targetTag||"")' "$STATUS_JSON")"
TARGET_COMMIT="$(node -e 'const s=JSON.parse(process.argv[1]); process.stdout.write(s.targetCommit||"")' "$STATUS_JSON")"
REASON="$(node -e 'const s=JSON.parse(process.argv[1]); process.stdout.write(s.reason||"")' "$STATUS_JSON")"

log "探测结果: $REASON"

if [ "$UPDATE_AVAILABLE" != "true" ] && [ "$FORCE_BUILD" != "1" ]; then
  log "当前系统安装的 DeepSeek Harness 已是最新版本，无需重新编译。"
  exit 0
fi

# 若 pending-deb 已经对应同一个目标 commit，则避免重复编译
if [ -f "$PENDING_FILE" ] && [ "$FORCE_BUILD" != "1" ] && [ -f "$STATE_DIR/pending-commit.txt" ]; then
  PENDING_COMMIT="$(cat "$STATE_DIR/pending-commit.txt" 2>/dev/null || true)"
  if [ "$PENDING_COMMIT" = "$TARGET_COMMIT" ]; then
    log "目标提交 (${TARGET_COMMIT:0:10}) 的安装包已编译就绪并处于待安装队列，跳过重复编译。"
    exit 0
  fi
fi

DISPLAY_TARGET="${TARGET_TAG:-${TARGET_COMMIT:0:10}}"
log "发现新版本构建任务: target=$DISPLAY_TARGET (ref=$TARGET_REF, commit=${TARGET_COMMIT:0:10})"
notify_desktop "发现 DeepSeek Harness 新版本" "正在后台下载并编译官方最新版本 (${DISPLAY_TARGET})..."

RESULT_TMP="$(mktemp /tmp/dsh-deb-result-XXXXXX)"
chown "$BUILD_USER":"$BUILD_USER" "$RESULT_TMP"
trap 'rm -f "$RESULT_TMP"; dsh_cleanup_toolchain_shims' EXIT

BUILD_ARGS=(--checkout "$TARGET_REF" --channel "$ACTIVE_CHANNEL" --result-file "$RESULT_TMP")
if [ -n "$TARGET_TAG" ]; then
  BUILD_ARGS+=(--tag "$TARGET_TAG")
fi

if ! "$SELF_DIR/build-deb.sh" "${BUILD_ARGS[@]}"; then
  log "错误: 自动构建或对齐补丁应用失败，保留当前已安装版本；请查看日志（$0 --check-only / 手动执行 build-deb.sh 诊断）。"
  notify_desktop "DeepSeek Harness 自动更新失败" "新版本构建失败（通常是对齐补丁无法应用到上游改动）。当前版本保持不变，请检查更新日志。"
  exit 1
fi
restore_repo_sandbox_suid

NEW_DEB="$(head -n 1 "$RESULT_TMP" | tr -d '\r\n')"
if [ -z "$NEW_DEB" ] || [ ! -f "$NEW_DEB" ]; then
  log "错误: 编译打包脚本未返回有效的 .deb 文件路径。"
  exit 1
fi

if [ "$INSTALL_MODE" = "defer" ] && [ "$APPLY_NOW" != "1" ] && is_desktop_running; then
  printf '%s\n' "$NEW_DEB" > "$PENDING_FILE"
  printf '%s\n' "$TARGET_COMMIT" > "$STATE_DIR/pending-commit.txt"
  log "新版本安装包已编译完成 ($(basename "$NEW_DEB"))；因桌面端正在运行，已加入待安装队列（关闭桌面端或运行 sudo dsh-updater apply-now 即刻生效）。"
  notify_desktop "DeepSeek Harness 新版已编译就绪" "版本 ${DISPLAY_TARGET} 已打包完成，关闭桌面端后将自动升级（或执行 sudo dsh-updater apply-now）。"
else
  rm -f "$STATE_DIR/pending-commit.txt"
  install_deb_package "$NEW_DEB"
fi
