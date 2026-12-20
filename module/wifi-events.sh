#!/system/bin/sh
# Some ROMs preserve addresses and carrier counters even while Wi-Fi is off.
state=/data/adb/smart_wired_wireless_adb
mkdir -p "$state"
if [ "${1:-}" != --locked ]; then
    exec /data/adb/ksu/bin/busybox flock -n -x "$state/wifi-events.lock" /system/bin/sh "$0" --locked
fi
mod=${0%/*}
previous=unknown
ram=/dev/smart_adb_runtime
last_sample=0
last_link=unknown
while [ ! -e "$mod/disable" ] && [ ! -e "$mod/remove" ]; do
    read -r up rest < /proc/uptime
    up=${up%%.*}
    link=unknown
    if [ -r /sys/class/net/wlan0/carrier_changes ]; then read -r link < /sys/class/net/wlan0/carrier_changes; fi
    if [ "$link" != "$last_link" ] || [ -e "$ram/link_changed" ] || [ "$up" -ge "$last_sample" ]; then
    rm -f "$ram/link_changed"
    if [ "$link" != "$last_link" ] && [ "$last_link" != unknown ]; then
        touch "$ram/fast"
    fi
    last_link=$link
    status=$(/data/adb/ksu/bin/busybox timeout 4 cmd wifi status 2>/dev/null)
    read -r observed rest < /proc/uptime
    { printf '%s\n' "${observed%%.*}"; printf '%s\n' "$status"; } > /dev/smart_adb_runtime/wifi.new
    mv /dev/smart_adb_runtime/wifi.new /dev/smart_adb_runtime/wifi
    current=unknown
    case "$status" in
        *'Wifi is connected to "'*) current=connected ;;
        *'Wifi is disabled'*|*'Wifi is not connected'*|*'Wifi is disconnected'*) current=disconnected ;;
    esac
    if [ "$current" != "$previous" ] && [ "$current" != unknown ]; then touch "$ram/fast"; fi
    if [ "$current" = disconnected ] && [ "$previous" != disconnected ]; then
        printf '%s\n' "$(cat /proc/sys/kernel/random/uuid)" > "$state/wifi_generation.new"
        mv "$state/wifi_generation.new" "$state/wifi_generation"
    fi
    if [ "$current" != unknown ]; then previous=$current; fi
    interval=5
    if [ "$current" = unknown ]; then interval=1
    elif dumpsys power | grep -Eq 'mWakefulness=(Asleep|Dozing)'; then interval=25; fi
    if [ "$interval" = 25 ]; then touch "$ram/idle"; else rm -f "$ram/idle"; fi
    last_sample=$((up+interval))
    fi
    if [ -s "$state/timer_uptime" ] && [ -s "$state/deadline" ]; then
        read -r deadline < "$state/deadline"
        read -r target < "$state/timer_uptime"
        read -r elapsed rest < /proc/uptime
        if [ "${deadline:-0}" -gt 0 ] && [ "${elapsed%%.*}" -ge "${target:-0}" ]; then
            sh "$mod/control.sh" tick wifi
        fi
    fi
    remaining=$((last_sample-up))
    if [ "${deadline:-0}" -gt 0 ] || [ "$remaining" -le 1 ] || [ ! -x "$mod/lib/wake" ]; then
        sleep 1
    else
        "$mod/lib/wake" link "$remaining"
        case $? in
            0) touch "$ram/link_changed"; sleep 1;;
            1) ;;
            *) sleep 1;;
        esac
    fi
done
