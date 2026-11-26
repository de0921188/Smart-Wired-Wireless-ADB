#!/system/bin/sh
mod=${0%/*}
until [ "$(getprop sys.boot_completed)" = 1 ] &&
    [ "$(am get-started-user-state 0 2>/dev/null)" = RUNNING_UNLOCKED ]; do
    sleep 3
done
sh "$mod/control.sh" boot
while [ ! -e "$mod/disable" ] && [ ! -e "$mod/remove" ]; do
    sh "$mod/control.sh" tick
    sleep 5
done
sh "$mod/control.sh" release_wake
