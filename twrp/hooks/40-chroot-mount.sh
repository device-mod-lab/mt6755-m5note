#!/system/bin/sh
# 40-chroot-mount.sh — 挂载 Debian chroot 文件系统（TWRP/recovery 版）
CONF=/data/adb/twrp.conf
[ -f "$CONF" ] && . "$CONF"
[ "${ENABLE_CHROOT_MOUNT:-1}" = "1" ] || exit 0
B=/data/debian/bin/busybox
D=/data/debian
MODDIR=${0%/*}
ERRLOG="$MODDIR/error.log"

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
while [ ! -x "$B" ] && [ $i -lt 30 ]; do sleep 1; i=$((i+1)); done
if [ ! -x "$B" ]; then logerr "busybox missing, abort"; exit 1; fi

do_mount proc "$D/proc" $B mount -t proc proc "$D/proc"
do_mount sys "$D/sys" $B mount -t sysfs sys "$D/sys"
do_mount dev "$D/dev" $B mount -o bind /dev "$D/dev"
do_mount devpts "$D/dev/pts" $B mount -t devpts devpts "$D/dev/pts"

rm -f "$D/dev/ptmx" 2>/dev/null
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
chmod 755 "$D/run/sshd" 2>/dev/null

# /dev/shm 里预留 supervisor 目录（easytier 等日志进内存需要；recovery 的 /dev 是 bind 的宿主 /dev）
mkdir -p /dev/shm/supervisor 2>/dev/null || $B mkdir -p /dev/shm/supervisor 2>/dev/null

for n in cache custom system; do
  dst=$D/mnt/android/$n
  mkdir -p "$dst" 2>/dev/null || { logerr "mkdir failed: $dst"; continue; }
  case "$n" in
    cache)   dev=/dev/block/mmcblk0p30 ;;
    custom)  dev=/dev/block/mmcblk0p3 ;;
    system)  dev=/dev/block/mmcblk0p29 ;;
  esac
  if [ ! -b "$dev" ]; then
    logerr "block device $dev missing, fallback bind /$n"
    do_mount "host-$n" "$dst" $B mount -o bind "/$n" "$dst"
    if [ "$n" = "system" ] && mounted "$dst"; then
      $B mount -o remount,rw "$dst" 2>/dev/null || logerr "remount bind $dst rw failed"
    fi
    continue
  fi
  do_mount "host-$n" "$dst" $B mount -t ext4 -o rw "$dev" "$dst"
done

exit 0
