#!/system/bin/sh
# one-shot：开机后用静态 IP 替换 DHCP 地址。长等待保持原样（用户强调：WiFi 关联慢，不能缩短）。
IP=192.168.31.213
PREFIX=24
IFACE=wlan0
MODDIR=${0%/*}
ERRLOG="$MODDIR/error.log"

log() { :; }
logerr() {
  if [ -f "$ERRLOG" ] && [ "$(wc -c < "$ERRLOG" 2>/dev/null)" -gt 65536 ]; then : > "$ERRLOG"; fi
  echo "[$(date '+%m-%d %H:%M:%S')] $1" >> "$ERRLOG" 2>/dev/null
}
addrs() {
  ip -4 -o addr show dev "$IFACE" 2>/dev/null | sed -n 's/.*inet \([0-9.]*\/[0-9]*\).*/\1/p'
}

i=0
while [ "$(getprop sys.boot_completed)" != "1" ] && [ $i -lt 150 ]; do
  sleep 2
  i=$((i+1))
done
[ "$(getprop sys.boot_completed)" = "1" ] || logerr "boot_completed timeout, continue anyway"

i=0
while [ $i -lt 90 ]; do
  i=$((i+1))
  addrs | grep -q '^192\.168\.31\.' && break
  sleep 2
done
if ! addrs | grep -q '^192\.168\.31\.'; then
  logerr "no 192.168.31.x on $IFACE after 180s, skip static IP"
  exit 0
fi

sleep 2
echo 1 > /proc/sys/net/ipv4/conf/$IFACE/promote_secondaries 2>/dev/null
echo 1 > /proc/sys/net/ipv4/conf/all/promote_secondaries 2>/dev/null

if ! addrs | grep -q "^${IP}/${PREFIX}$"; then
  ip addr add "$IP/$PREFIX" dev "$IFACE" 2>/dev/null || logerr "ip addr add $IP/$PREFIX failed"
fi

for a in $(addrs); do
  [ "$a" = "$IP/$PREFIX" ] && continue
  ip addr del "$a" dev "$IFACE" 2>/dev/null
done

log "final: $(addrs | tr '\n' ' ')"
exit 0
