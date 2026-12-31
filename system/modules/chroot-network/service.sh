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
i=0
while [ ! -d /data/debian/etc ] && [ $i -lt 60 ]; do sleep 1; i=$((i+1)); done
[ -d /data/debian/etc ] || { logerr "/data/debian/etc missing, abort"; exit 1; }

# 等 DNS 最多 30 秒，超时用网关/公共 DNS 兜底（保持原逻辑）
i=0
while [ -z "$(getprop net.dns1)" ] && [ "$i" -lt 30 ]; do
  i=$((i+1)); sleep 1
done
DNS1=$(getprop net.dns1)
DNS2=$(getprop net.dns2)
GW=$(ip route show table 0 2>/dev/null | grep '^default' | head -1 | cut -d' ' -f3)
R=/data/debian/etc/resolv.conf
: > "$R" 2>/dev/null || logerr "cannot write $R"
[ -n "$DNS1" ] && echo "nameserver $DNS1" >> "$R"
[ -n "$DNS2" ] && echo "nameserver $DNS2" >> "$R"
if ! grep -q '^nameserver' "$R" 2>/dev/null; then
  if [ -n "$GW" ]; then echo "nameserver $GW" >> "$R"; else echo "nameserver 223.5.5.5" >> "$R"; fi
fi
chmod 644 "$R" 2>/dev/null
log "DNS1=${DNS1:-none} DNS2=${DNS2:-none} GW=${GW:-none}"

apply_routes() {
  ROUTE_CONF=/data/adb/chroot-routes.conf
  [ -f "$ROUTE_CONF" ] || return 0
  RULE_CIDRS=""
  RULE_PREF=9000
  . "$ROUTE_CONF"
  for cidr in $RULE_CIDRS; do
    case "$cidr" in
      */*)
        if ip rule show 2>/dev/null | grep -q "^${RULE_PREF}:.*to ${cidr}.*lookup main"; then
          :
        elif ip rule add to "$cidr" lookup main pref "$RULE_PREF" 2>/dev/null; then
          log "route rule added: $cidr"
        else
          logerr "route rule add failed: $cidr"
        fi
        ;;
      *) logerr "invalid route CIDR: $cidr" ;;
    esac
  done
}

apply_routes
sleep 5
apply_routes
