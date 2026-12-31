#!/system/bin/sh
MODDIR=${0%/*}
B=/data/debian/bin/busybox
D=/data/debian
ERRLOG="$MODDIR/error.log"

# 正常输出进黑洞；只有严重/失败才写 error.log（同脚本目录，方便查看，64KB 封顶）
log() { :; }
logerr() {
  if [ -f "$ERRLOG" ] && [ "$(wc -c < "$ERRLOG" 2>/dev/null)" -gt 65536 ]; then : > "$ERRLOG"; fi
  echo "[$(date '+%m-%d %H:%M:%S')] $1" >> "$ERRLOG" 2>/dev/null
}
mounted() { grep -q " $1 " /proc/mounts 2>/dev/null; }
do_mount() {
  label=$1; target=$2; shift 2
  if mounted "$target"; then return 0; fi
  if "$@" 2>/dev/null; then return 0; fi
  logerr "mount failed: $label ($target)"
  return 1
}

i=0
while [ "$(getprop sys.boot_completed)" != "1" ] && [ $i -lt 60 ]; do sleep 1; i=$((i+1)); done
[ "$(getprop sys.boot_completed)" = "1" ] || logerr "boot_completed timeout, continue anyway"
i=0
while [ ! -x "$B" ] && [ $i -lt 30 ]; do sleep 1; i=$((i+1)); done
if [ ! -x "$B" ]; then logerr "busybox missing, abort"; exit 1; fi

do_mount proc "$D/proc" $B mount -t proc proc "$D/proc"
do_mount sys "$D/sys" $B mount -t sysfs sys "$D/sys"
do_mount dev "$D/dev" $B mount -o bind /dev "$D/dev"
do_mount devpts "$D/dev/pts" $B mount -t devpts devpts "$D/dev/pts"

rm -f "$D/dev/ptmx"
$B mknod "$D/dev/ptmx" c 5 2 2>/dev/null || logerr "mknod ptmx failed"
chown root:root "$D/dev/ptmx" 2>/dev/null
chmod 666 "$D/dev/ptmx" 2>/dev/null
if mounted "$D/dev/pts"; then
  $B mount -o remount,gid=5,mode=620 "$D/dev/pts" 2>/dev/null || logerr "devpts remount failed"
fi

mkdir -p "$D/tmp" "$D/var/log" "$D/var/lib/apt/lists" "$D/var/cache/apt" "$D/run/sshd" 2>/dev/null
do_mount tmp "$D/tmp" $B mount -t tmpfs tmpfs "$D/tmp"
do_mount varlog "$D/var/log" $B mount -t tmpfs -o size=64M tmpfs "$D/var/log"
mkdir -p "$D/var/log/supervisor" 2>/dev/null
do_mount aptlists "$D/var/lib/apt/lists" $B mount -t tmpfs -o size=128M tmpfs "$D/var/lib/apt/lists"
do_mount aptcache "$D/var/cache/apt" $B mount -t tmpfs -o size=128M tmpfs "$D/var/cache/apt"
# new-api 文件日志进内存(tmpfs, 300M 上限), 不刷盘
# supervisor 日志进 /dev/shm(内存)
mkdir -p "$D/dev/shm/supervisor" 2>/dev/null
do_mount nalog "$D/opt/new-api/logs" $B mount -t tmpfs -o size=300M tmpfs "$D/opt/new-api/logs"
chmod 755 "$D/run/sshd" 2>/dev/null

# Android 外部分区直接挂块设备进 chroot（df 显示短设备名，重复执行不叠加）
for n in cache custom system; do
  dst=$D/mnt/android/$n
  mkdir -p "$dst" 2>/dev/null || { logerr "mkdir failed: $dst"; continue; }
  case "$n" in
    cache)   dev=/dev/block/mmcblk0p30 ;;
    custom)  dev=/dev/block/mmcblk0p3 ;;
    system)  dev=/dev/block/mmcblk0p29 ;;
  esac
  # 若已挂载但不是目标设备(旧错误绑定), 先卸载再挂
  if mounted "$dst"; then
    cur=$(grep " $dst " /proc/mounts 2>/dev/null | awk "{print \$1}")
    if [ -n "$cur" ] && [ "$cur" != "$dev" ]; then
      $B umount "$dst" 2>/dev/null || logerr "umount stale $dst ($cur) failed"
    fi
  fi
  if [ ! -b "$dev" ]; then
    logerr "block device $dev missing, fallback bind /$n"
    do_mount "host-$n" "$dst" $B mount -o bind "/$n" "$dst"
    if [ "$n" = "system" ] && mounted "$dst"; then
      $B mount -o remount,rw "$dst" 2>/dev/null || logerr "remount bind $dst rw failed"
    fi
    continue
  fi
  # system 必须先 ro 挂再 remount rw: 直接 rw 会和 Android 已有的 ro 挂载冲突(EBUSY)
  if [ "$n" = "system" ]; then
    do_mount "host-system" "$dst" $B mount -t ext4 -o ro "$dev" "$dst"
    if mounted "$dst"; then
      $B mount -o remount,rw "$dst" 2>/dev/null || logerr "remount system rw failed"
    fi
    continue
  fi
  do_mount "host-$n" "$dst" $B mount -t ext4 -o rw "$dev" "$dst"
done

exit 0
