#!/system/bin/sh
MODDIR=${0%/*}
ERRLOG="$MODDIR/error.log"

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
sleep 2

PORT=5555
setprop service.adb.tcp.port "$PORT"
stop adbd 2>/dev/null || logerr "stop adbd failed"
start adbd 2>/dev/null || logerr "start adbd failed"
sleep 2
[ "$(getprop service.adb.tcp.port)" = "$PORT" ] || logerr "service.adb.tcp.port is not $PORT"
