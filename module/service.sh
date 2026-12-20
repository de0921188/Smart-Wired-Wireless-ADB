#!/system/bin/sh
umask 077
mod=${0%/*}
ram=/dev/smart_adb_runtime
mkdir -p "$ram"
if [ "${1:-}" != --locked ]; then
    # Reserve FD 3 for the flock parent; do not leak it to daemon children.
    exec 3<&-
    exec /data/adb/ksu/bin/busybox flock -n -x "$ram/service.lock" /system/bin/sh "$0" --locked "$@"
fi
# The waiting flock parent owns the lock. Children must not prolong its lifetime.
exec 3<&-
shift
until [ "$(getprop sys.boot_completed)" = 1 ] &&
    [ "$(am get-started-user-state 0 2>/dev/null)" = RUNNING_UNLOCKED ]; do
    [ ! -e "$mod/disable" ] && [ ! -e "$mod/remove" ] || exit 0
    sleep 3
done
[ ! -e "$mod/disable" ] && [ ! -e "$mod/remove" ] || exit 0
sh "$mod/wifi-events.sh" >/dev/null 2>&1 &
sh "$mod/control.sh" boot
shortcut_action=auto
[ "${1:-}" != --hot-install ] || shortcut_action=install
sh "$mod/shortcut.sh" "$shortcut_action" >/dev/null 2>&1 &
last_usb=unknown
read_node() { value=unknown; if [ -r "$1" ]; then read -r value < "$1" || true; fi; }
while [ ! -e "$mod/disable" ] && [ ! -e "$mod/remove" ]; do
    read -r uptime rest < /proc/uptime
    printf '%s %s\n' "$$" "${uptime%%.*}" > "$ram/alive.new"
    mv "$ram/alive.new" "$ram/alive"
    read_node /sys/class/power_supply/usb/present
    usb=$value
    # Preserve a bounded Wi-Fi reconciliation even when sysfs never changes.
    stamp=0
    if [ -r "$ram/wifi" ]; then read -r stamp < "$ram/wifi"; fi
    if [ "$((${uptime%%.*}-stamp))" -gt 40 ]; then
        sh "$mod/wifi-events.sh" >/dev/null 2>&1 &
    fi
    if [ "$usb" != 0 ] || [ "$usb" != "$last_usb" ]; then
        sh "$mod/control.sh" tick all
    else
        sh "$mod/control.sh" tick wifi
    fi
    last_usb=$usb
    wait=5
    if [ -e "$ram/idle" ] && [ "$usb" = 0 ] && [ ! -e "$ram/context_active" ]; then wait=15; fi
    if [ -e "$ram/fast" ]; then rm -f "$ram/fast"; wait=2; fi
    if [ -x "$mod/lib/wake" ] && "$mod/lib/wake" change "$wait" 2>/dev/null; then continue; fi
    while [ "$wait" -gt 0 ]; do
        sleep 1
        read_node /sys/class/power_supply/usb/present
        [ "$value" = "$last_usb" ] && [ ! -e "$ram/fast" ] || break
        wait=$((wait-1))
    done
done
rm -f "$ram/alive"
sh "$mod/control.sh" release_wake
