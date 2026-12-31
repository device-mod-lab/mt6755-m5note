#!/system/bin/sh
# 只起一次 watchdog；重复运行先按 pidfile 去重，再重启。
MODDIR=${0%/*}
ERRLOG="$MODDIR/error.log"
PIDFILE=/data/local/tmp/chroot-netfix.pid

log() { :; }
logerr() {
  if [ -f "$ERRLOG" ] && [ "$(wc -c < "$ERRLOG" 2>/dev/null)" -gt 65536 ]; then : > "$ERRLOG"; fi
  echo "[$(date '+%m-%d %H:%M:%S')] $1" >> "$ERRLOG" 2>/dev/null
}
wait_boot() {
  i=0
  while [ "$(getprop sys.boot_completed)" != "1" ] && [ $i -lt 60 ]; do sleep 1; i=$((i+1)); done
  [ "$(getprop sys.boot_completed)" = "1" ] || logerr "boot_completed timeout, continue anyway"
}
wait_boot

if [ -f "$PIDFILE" ]; then
  old=$(cat "$PIDFILE" 2>/dev/null)
  if [ -n "$old" ] && tr '\0' ' ' < "/proc/$old/cmdline" 2>/dev/null | grep -q 'chroot-netfix/watchdog.sh'; then
    kill "$old" 2>/dev/null
    sleep 1
    kill -9 "$old" 2>/dev/null
    log "stopped old watchdog pid=$old"
  fi
fi

[ -f "$MODDIR/watchdog.sh" ] || { logerr "watchdog.sh missing, abort"; exit 1; }
setsid nohup sh "$MODDIR/watchdog.sh" >/dev/null 2>&1 < /dev/null &
pid=$!
echo "$pid" > "$PIDFILE"
sleep 1
if kill -0 "$pid" 2>/dev/null; then log "watchdog started pid=$pid"; else logerr "watchdog failed to start"; fi
