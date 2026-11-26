#!/system/bin/sh
state=/data/adb/smart_wired_wireless_adb
sh "${0%/*}/shortcut.sh" remove >/dev/null 2>&1 || true
if [ -s "$state/trusted" ] || [ "$(cat "$state/deadline" 2>/dev/null || echo 0)" -gt 0 ]; then
    settings put global adb_wifi_enabled 0
fi
rm -rf /data/adb/smart_wired_wireless_adb
