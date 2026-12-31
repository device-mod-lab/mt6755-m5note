#!/system/bin/sh
# 50-chroot-services.sh — recovery 版，与 Magisk 版同逻辑，不等待 sys.boot_completed
CONF=/data/adb/twrp.conf
[ -f "$CONF" ] && . "$CONF"
[ "${ENABLE_CHROOT_SERVICES:-1}" = "1" ] || exit 0
D=/data/debian
MODDIR=${0%/*}
ERRLOG="$MODDIR/error.log"

log() { :; }
logerr() {
  if [ -f "$ERRLOG" ] && [ "$(wc -c < "$ERRLOG" 2>/dev/null)" -gt 65536 ]; then : > "$ERRLOG"; fi
  echo "[$(date '+%m-%d %H:%M:%S')] $1" >> "$ERRLOG" 2>/dev/null
}
sup_up() { $D/bin/busybox chroot $D /usr/bin/supervisorctl -c /etc/supervisor/supervisord.conf pid >/dev/null 2>&1; }

i=0
while [ ! -x "$D/bin/busybox" ] && [ $i -lt 30 ]; do sleep 1; i=$((i+1)); done
if [ ! -x "$D/bin/busybox" ]; then logerr "busybox missing, abort"; exit 1; fi
i=0
while [ ! -f "$D/proc/version" ] && [ $i -lt 60 ]; do sleep 1; i=$((i+1)); done
[ -f "$D/proc/version" ] || { logerr "chroot proc not mounted, abort"; exit 1; }
sup_up && { log "supervisord already up"; exit 0; }

# 双保险：supervisor 日志目录（easytier 等 /dev/shm 日志）必须在 chroot 里存在
mkdir -p /dev/shm/supervisor 2>/dev/null || $D/bin/busybox mkdir -p /dev/shm/supervisor 2>/dev/null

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
