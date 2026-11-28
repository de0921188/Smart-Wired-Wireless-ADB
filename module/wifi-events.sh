#!/system/bin/sh
# Some ROMs preserve addresses and carrier counters even while Wi-Fi is off.
state=/data/adb/smart_wired_wireless_adb
mkdir -p "$state"
if [ "${1:-}" != --locked ]; then
    exec /data/adb/ksu/bin/busybox flock -n -x "$state/wifi-events.lock" /system/bin/sh "$0" --locked
fi
mod=${0%/*}
previous=unknown
while [ ! -e "$mod/disable" ] && [ ! -e "$mod/remove" ]; do
    status=$(cmd wifi status 2>/dev/null)
    read -r observed rest < /proc/uptime
    { printf '%s\n' "${observed%%.*}"; printf '%s\n' "$status"; } > /dev/smart_adb_runtime/wifi.new
    mv /dev/smart_adb_runtime/wifi.new /dev/smart_adb_runtime/wifi
    current=unknown
    case "$status" in
        *'Wifi is connected to "'*) current=connected ;;
        *'Wifi is disabled'*|*'Wifi is not connected'*|*'Wifi is disconnected'*) current=disconnected ;;
    esac
    if [ "$current" = disconnected ] && [ "$previous" != disconnected ]; then
        printf '%s\n' "$(cat /proc/sys/kernel/random/uuid)" > "$state/wifi_generation.new"
        mv "$state/wifi_generation.new" "$state/wifi_generation"
    fi
    if [ "$current" != unknown ]; then previous=$current; fi
    if [ -s "$state/timer_uptime" ] && [ -s "$state/deadline" ]; then
        read -r deadline < "$state/deadline"
        read -r target < "$state/timer_uptime"
        read -r elapsed rest < /proc/uptime
        if [ "${deadline:-0}" -gt 0 ] && [ "${elapsed%%.*}" -ge "${target:-0}" ]; then
            sh "$mod/control.sh" tick wifi
        fi
    fi
    sleep 1
done
