#!/system/bin/sh
# 70-static-ip.sh — recovery 版。等待/参数从 /data/adb/twrp.conf 读，可按需放宽
MODDIR=${0%/*}
ERRLOG="$MODDIR/error.log"
CONF=/data/adb/twrp.conf
[ -f "$CONF" ] && . "$CONF"
[ "${ENABLE_STATIC_IP:-1}" = "1" ] || exit 0
WIFITIMEOUT="${WIFITIMEOUT:-30}"
WIFIINTERVAL="${WIFIINTERVAL:-1}"
USE_STATIC_IP="${USE_STATIC_IP:-1}"
STATIC_IP="${STATIC_IP:-192.168.31.213}"
PREFIX="${PREFIX:-24}"
GATEWAY="${GATEWAY:-192.168.31.1}"
export LD_LIBRARY_PATH=/system/lib64:/system/vendor/lib64:/system/lib

log() { :; }
logerr() {
  if [ -f "$ERRLOG" ] && [ "$(wc -c < "$ERRLOG" 2>/dev/null)" -gt 65536 ]; then : > "$ERRLOG"; fi
  echo "[$(date '+%m-%d %H:%M:%S')] $1" >> "$ERRLOG" 2>/dev/null
}

i=0
while [ $i -lt "$WIFITIMEOUT" ]; do
  ip link show wlan0 2>/dev/null | grep -q 'LOWER_UP' && break
  sleep "$WIFIINTERVAL"; i=$((i+1))
done
if ! ip link show wlan0 2>/dev/null | grep -q 'LOWER_UP'; then
  logerr "wlan0 LOWER_UP timeout after $WIFITIMEOUT s, skip static IP"; exit 0
fi

if [ "$USE_STATIC_IP" = "1" ]; then
  sleep 3
  ip -4 -o addr show dev wlan0 2>/dev/null | grep -q "$STATIC_IP/$PREFIX" ||
    ip addr add "$STATIC_IP/$PREFIX" dev wlan0 2>/dev/null || logerr "ip addr add failed"
  ip route show 2>/dev/null | grep -q "^default via $GATEWAY" ||
    ip route add default via "$GATEWAY" dev wlan0 2>/dev/null || logerr "ip route add default failed"
fi

ip -6 addr show dev wlan0 2>/dev/null | grep -q 'scope global' || {
  echo 1 > /proc/sys/net/ipv6/conf/wlan0/accept_ra 2>/dev/null
  echo 1 > /proc/sys/net/ipv6/conf/wlan0/autoconf 2>/dev/null
  echo 1 > /proc/sys/net/ipv6/conf/wlan0/disable_ipv6 2>/dev/null
  sleep 1
  echo 0 > /proc/sys/net/ipv6/conf/wlan0/disable_ipv6 2>/dev/null
  sleep 5
}
exit 0
