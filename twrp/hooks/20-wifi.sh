#!/system/bin/sh
# 20-wifi.sh — hybrid recovery WiFi (wpa_cli reassociate一次触发关联)
# SSID/PSK/等待 从 /data/adb/twrp.conf 读，不再写死
CONF=/data/adb/twrp.conf
[ -f "$CONF" ] && . "$CONF"
[ "${ENABLE_WIFI:-1}" = "1" ] || exit 0
SSID="${SSID:-your-wifi-ssid}"; PSK="${PSK:-your-wifi-password}"; WPA_WAIT="${WPA_WAIT:-20}"

grep -q " /system " /proc/mounts 2>/dev/null || mount -o rw /dev/block/mmcblk0p29 /system 2>/dev/null
[ -L /vendor ] || ln -sf /system/vendor /vendor 2>/dev/null

[ -e /dev/wmtWifi ] || /system/vendor/bin/wmt_loader >/dev/null 2>&1
/system/vendor/bin/wmt_launcher -p /vendor/firmware/ >/dev/null 2>&1 < /dev/null &
sleep 10

printf "1\n" > /dev/wmtWifi 2>/dev/null
sleep 3
ip link set wlan0 up 2>/dev/null

mkdir -p /data/misc/wifi/sockets 2>/dev/null
chmod 777 /data/misc/wifi/sockets 2>/dev/null
cat > /data/wpa.conf <<WCONF
ctrl_interface=/data/misc/wifi/sockets
network={
    ssid="$SSID"
    psk="$PSK"
    key_mgmt=WPA-PSK
}
WCONF
killall wpa_supplicant 2>/dev/null
sleep 1
LD_LIBRARY_PATH=/system/lib64:/system/vendor/lib64:/system/lib \
    /system/bin/wpa_supplicant -Dnl80211 -iwlan0 -c /data/wpa.conf >/dev/null 2>&1 < /dev/null &
sleep 5

timeout 3 /system/bin/wpa_cli -p /data/misc/wifi/sockets -i wlan0 reassociate </dev/null >/dev/null 2>&1
sleep "$WPA_WAIT"
exit 0
