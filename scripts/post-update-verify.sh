#!/bin/bash
# 在自动更新完成后由 root 定时运行，验证：新版本已安装、锁 fd 不再泄漏、后续 updater 可获取锁。
OUT="${VERIFY_OUT:-/tmp/deepseek-harness-post-update-verify.txt}"
exec >"$OUT" 2>&1
echo "=== Post-update verification $(date -Iseconds) ==="
echo "--- installed package ---"
dpkg-query -W -f='${Package} ${Version} ${Status}\n' deepseek-harness 2>&1
echo "--- build-info ---"
cat "/opt/DeepSeek Harness/build-info.json" 2>&1; echo
echo "--- pending files ---"
ls -la /var/lib/deepseek-harness/ 2>&1
echo "--- running desktop app ---"
MAIN_PAT='^/opt/DeepSeek Harness/deepseek-harness( --updated)?$'
PID="$(pgrep -f "$MAIN_PAT" | head -1)"
echo "main_pid=$PID"
if [ -n "$PID" ]; then
  ps -p "$PID" -o pid,ppid,lstart,args 2>&1 | cut -c1-240
  echo "cmdline: $(tr '\0' ' ' < "/proc/$PID/cmdline" 2>/dev/null)"
  echo "fd9: $(readlink "/proc/$PID/fd/9" 2>&1)"
fi
echo "--- lock file ---"
LOCK=/tmp/deepseek-harness-auto-updater.lock
ls -la "$LOCK" 2>&1
HOLDERS=""
for link in /proc/[0-9]*/fd/*; do
  [ "$(readlink "$link" 2>/dev/null || true)" = "$LOCK" ] || continue
  p="${link#/proc/}"; p="${p%%/*}"
  HOLDERS="$HOLDERS $p"
done
echo "lock holders:${HOLDERS:- none}"
if flock -n "$LOCK" -c 'echo LOCK_FREE_OK' 2>&1; then echo "LOCK_ACQUIRABLE=yes"; else echo "LOCK_ACQUIRABLE=no"; fi
echo "--- subsequent dsh-updater apply-now (no pending; should report already up-to-date, not '另一个任务正在运行') ---"
timeout 90 /usr/bin/dsh-updater apply-now > /tmp/dsh-post-verify-apply.log 2>&1
echo "apply_now_exit=$?"
cat /tmp/dsh-post-verify-apply.log 2>&1
echo "--- crash reports ---"
ls -lat /var/crash 2>/dev/null | grep -i deepseek | head -3 || true
[ -z "$(ls /var/crash 2>/dev/null | grep -i deepseek)" ] && echo "no deepseek crash reports"
echo "--- ydotoold ---"
systemctl is-active ydotoold 2>&1
echo "=== END ==="
chmod 0644 "$OUT" 2>/dev/null || true
