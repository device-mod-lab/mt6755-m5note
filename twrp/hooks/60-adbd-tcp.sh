#!/system/bin/sh
# 60-adbd-tcp.sh — recovery 版，kill adbd 靠 recovery init 带 TCP 拉起
CONF=/data/adb/twrp.conf
[ -f "$CONF" ] && . "$CONF"
[ "${ENABLE_ADBD_TCP:-1}" = "1" ] || exit 0
MODDIR=${0%/*}
ERRLOG="$MODDIR/error.log"
ADB_TCP_PORT="${ADB_TCP_PORT:-5555}"

logerr() {
  if [ -f "$ERRLOG" ] && [ "$(wc -c < "$ERRLOG" 2>/dev/null)" -gt 65536 ]; then : > "$ERRLOG"; fi
  echo "[$(date '+%m-%d %H:%M:%S')] $1" >> "$ERRLOG" 2>/dev/null
}

setprop service.adb.tcp.port "$ADB_TCP_PORT" 2>/dev/null || logerr "setprop adb port failed"
kill $(pidof adbd) 2>/dev/null || logerr "kill adbd failed"
i=0
while [ -z "$(pidof adbd)" ] && [ $i -lt 10 ]; do sleep 1; i=$((i+1)); done
[ -n "$(pidof adbd)" ] || logerr "adbd did not come back after kill"
exit 0
