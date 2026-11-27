#!/system/bin/sh
mod=${0%/*}
until [ "$(getprop sys.boot_completed)" = 1 ] &&
    [ "$(am get-started-user-state 0 2>/dev/null)" = RUNNING_UNLOCKED ]; do
    sleep 3
done
sh "$mod/wifi-events.sh" >/dev/null 2>&1 &
watcher=$!
trap 'kill "$watcher" 2>/dev/null || true' EXIT
sh "$mod/control.sh" boot
# Shortcut errors must not stop ADB automation. Locked installs are deferred here.
sh "$mod/shortcut.sh" auto >/dev/null 2>&1 || true
while [ ! -e "$mod/disable" ] && [ ! -e "$mod/remove" ]; do
    sh "$mod/control.sh" tick
    sleep 5
done
sh "$mod/control.sh" release_wake
