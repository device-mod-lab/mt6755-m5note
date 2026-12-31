#!/system/bin/sh
# One shot after boot settles. No polling.
# 1) wait boot_completed
# 2) wait for the static address (so WiFi is really up before touching wifiadmin)
# 3) force-stop on-demand apps (they stay dead)
# 4) SIGSTOP freeze DISABLED 2026-11-22 (user request). Processes are logged, not stopped.
#
# 2026-11-21: removed com.mediatek.atci.service / com.mediatek.engineermode /
# com.meizu.mzbasestationsafe from the freeze list. All three belong to the
# MTK/Flyme radio + connectivity stack. atci was observed being killed and
# relaunched by system_server (pid 2654 -> 4900), which silently voids the
# freeze and breaks network self-healing. Radio-related processes must stay
# alive on this box.

LOG=/data/adb/postboot-tune.log
STATIC=192.168.31.213

log() { echo "[tune] $(date '+%m-%d %H:%M:%S') $*" >> "$LOG"; }

i=0
while [ "$(getprop sys.boot_completed)" != "1" ] && [ $i -lt 300 ]; do
  sleep 2
  i=$((i+1))
done
[ "$(getprop sys.boot_completed)" = "1" ] || { log "boot timeout, exit"; exit 0; }

sleep 40

i=0
while [ $i -lt 75 ]; do
  ip -4 addr show wlan0 2>/dev/null | grep -q "inet $STATIC/" && break
  sleep 2
  i=$((i+1))
done
net_ok=0
ip -4 addr show wlan0 2>/dev/null | grep -q "inet $STATIC/" && net_ok=1
[ $net_ok = 1 ] || log "warn: $STATIC not present, will skip wifiadmin"

for p in com.android.settings com.android.providers.downloads com.android.packageinstaller com.android.providers.calendar; do
  am force-stop "$p" >/dev/null 2>&1 && log "stopped $p"
done

# Telemetry only. No radio/connectivity processes here.
for p in com.mediatek.gba com.meizu.experiencedatasync ; do
  if [ "$p" = "" ] && [ $net_ok = 0 ]; then
    log "skip $p (no net)"
    continue
  fi
  pid=$(pidof "$p" 2>/dev/null)
  if [ -n "$pid" ]; then
    log "skip $p ($pid): freeze disabled 2026-11-22"
  else
    log "no proc $p"
  fi
done

log "done, system_server=$(pidof system_server)"
exit 0