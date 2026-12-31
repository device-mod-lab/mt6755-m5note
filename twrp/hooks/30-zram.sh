#!/system/bin/sh
# 30-zram.sh — zram swap (内存一半, 自包含, 幂等)
CONF=/data/adb/twrp.conf
[ -f "$CONF" ] && . "$CONF"
[ "${ENABLE_ZRAM:-1}" = "1" ] || exit 0

if grep -q zram0 /proc/swaps 2>/dev/null; then
    exit 0
fi
[ -e /dev/zram0 ] || mknod /dev/zram0 b 254 0 2>/dev/null
KB=$(grep MemTotal /proc/meminfo | cut -d: -f2 | tr -d ' ' | tr -d 'kB')
SZ=$(( KB * 512 ))
[ "$SZ" -le 0 ] && SZ=1461795328
echo "$SZ" > /sys/block/zram0/disksize 2>/dev/null
mkswap /dev/zram0 >/dev/null 2>&1
swapon -p 100 /dev/zram0 >/dev/null 2>&1
exit 0
