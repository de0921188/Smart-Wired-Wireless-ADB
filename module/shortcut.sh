#!/system/bin/sh
set -eu
umask 077
mod=${0%/*}
state=/data/adb/smart_wired_wireless_adb
busybox=/data/adb/ksu/bin/busybox
mkdir -p "$state"
if [ "${1:-}" != --locked ]; then
    exec "$busybox" timeout 18 "$busybox" flock -x "$state/shortcut.lock" /system/bin/sh "$0" --locked "$@"
fi
shift
action=${1:-auto}
save() {
    printf '%s\n' "$2" > "$state/$1.new"
    mv "$state/$1.new" "$state/$1"
}
helper() {
    CLASSPATH="$mod/lib/shortcut.dex" app_process /system/bin org.qingcode.smartadb.ShortcutInstaller "$1"
}
case "$action" in
    auto|install|retry|remove) ;;
    *) exit 2 ;;
esac
if [ "$action" = install ] || [ "$action" = retry ]; then
    rm -f "$state/shortcut_requested"
fi
if [ "$action" = auto ] && [ -f "$state/shortcut_requested" ]; then exit 0; fi
if [ "$(am get-started-user-state 0 2>/dev/null)" != RUNNING_UNLOCKED ]; then
    save shortcut_status 'DEFERRED'
    echo 'STATUS DEFERRED'
    exit 0
fi
if [ "$action" = remove ]; then
    helper remove
    exit
fi
if ! status=$(helper status 2>&1); then
    save shortcut_status 'FAILED'
    save shortcut_error "$status"
    printf '%s\n' "$status" >&2
    exit 1
fi
manager=$(printf '%s\n' "$status" | sed -n 's/^STATUS [A-Z]* //p' | tail -1)
case "$manager" in
    com.resukisu.resukisu|me.weishu.kernelsu|com.rifsxd.ksunext) ;;
    *) save shortcut_error "$status"; exit 1 ;;
esac
# Xiaomi exposes its desktop shortcut permission as app-op 10017.
# Match the manager's own shortcut flow; do not alter other permissions.
if [ -n "$(getprop ro.miui.ui.version.name)$(getprop ro.mi.os.version.name)" ]; then
    if ! permission=$(cmd appops set "$manager" 10017 allow 2>&1); then
        save shortcut_error "$permission"
        exit 1
    fi
fi
if ! result=$(helper ensure 2>&1); then
    save shortcut_status 'FAILED'
    save shortcut_error "$result"
    printf '%s\n' "$result" >&2
    exit 1
fi
case "$result" in
    *'STATUS PINNED '*|*'STATUS REQUESTED '*)
        save shortcut_requested 1
        save shortcut_error ''
        save shortcut_status "$result"
        printf '%s\n' "$result" ;;
    *) save shortcut_error "$result"; exit 1 ;;
esac
