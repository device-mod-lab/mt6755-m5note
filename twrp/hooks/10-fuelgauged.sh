#!/system/bin/sh
# 10-fuelgauged.sh — hybrid recovery 电量守护 (自包含, 显式路径, 不依赖环境)
CONF=/data/adb/twrp.conf
[ -f "$CONF" ] && . "$CONF"
[ "${ENABLE_FUELG:-1}" = "1" ] || exit 0

SYS=/system
VENDOR_LIB=/system/vendor/lib
SYS_LIB=/system/lib

# 幂等：已在跑就不重开（原来每次 & 会泄漏进程）
[ -n "$(pidof fuelgauged 2>/dev/null)" ] && exit 0

if ! grep -q " /system " /proc/mounts 2>/dev/null; then
    mount -o rw /dev/block/mmcblk0p29 /system 2>/dev/null
fi
[ -L /vendor ] || ln -sf $SYS/vendor /vendor 2>/dev/null

if [ -x /system/vendor/bin/fuelgauged ]; then
    LD_LIBRARY_PATH=$VENDOR_LIB:$SYS_LIB /system/vendor/bin/fuelgauged >/dev/null 2>&1 < /dev/null &
fi
exit 0
