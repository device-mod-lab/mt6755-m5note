#!/system/bin/sh
MODDIR=${0%/*}
D=/data/debian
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
sup_up() { $D/bin/busybox chroot $D /usr/bin/supervisorctl -c /etc/supervisor/supervisord.conf pid >/dev/null 2>&1; }

wait_boot
i=0
while [ ! -x "$D/bin/busybox" ] && [ $i -lt 30 ]; do sleep 1; i=$((i+1)); done
if [ ! -x "$D/bin/busybox" ]; then logerr "busybox missing, abort"; exit 1; fi
i=0
while [ ! -f "$D/proc/version" ] && [ $i -lt 60 ]; do sleep 1; i=$((i+1)); done
[ -f "$D/proc/version" ] || { logerr "chroot proc not mounted, abort"; exit 1; }
sup_up && { log "supervisord already up"; exit 0; }

unset LD_PRELOAD LD_LIBRARY_PATH
n=0
while [ $n -lt 3 ]; do
  n=$((n+1))
  setsid $D/bin/busybox chroot $D /bin/su -s /bin/sh - root -c "exec /usr/bin/supervisord -c /etc/supervisor/supervisord.conf"
  sleep 4
  if sup_up; then log "supervisord up (attempt $n)"; exit 0; fi
  log "supervisord attempt $n failed"
done
logerr "supervisord failed after 3 attempts"
exit 1
