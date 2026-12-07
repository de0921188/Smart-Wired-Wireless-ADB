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
trace="$state/shortcut_diagnostics.log"
: > "$trace"
helper() {
    CLASSPATH="$mod/lib/shortcut.dex" app_process /system/bin org.qingcode.smartadb.ShortcutInstaller "$1" 2>>"$trace"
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
if ! status=$(helper status); then
    save shortcut_status 'FAILED'
    issue=SHORTCUT_CREATE_FAILED
    if grep -q "^SHORTCUT_ERROR SHORTCUT_MANAGER_NOT_FOUND$" "$trace"; then issue=SHORTCUT_MANAGER_NOT_FOUND; fi
    save shortcut_error "$issue"
    printf '%s\n' "$issue" >&2
    exit 1
fi
manager=$(printf '%s\n' "$status" | sed -n 's/^STATUS [A-Z]* //p' | tail -1)
case "$manager" in
    ""|*[!a-zA-Z0-9_.]*) save shortcut_error SHORTCUT_INVALID_MANAGER; echo SHORTCUT_INVALID_MANAGER >&2; exit 1 ;;
    *) ;;
esac
# Xiaomi exposes its desktop shortcut permission as app-op 10017.
# Match the manager's own shortcut flow; do not alter other permissions.
if [ -n "$(getprop ro.miui.ui.version.name)$(getprop ro.mi.os.version.name)" ]; then
    if ! permission=$(cmd appops set "$manager" 10017 allow 2>&1); then
        save shortcut_error "$permission"
        exit 1
    fi
fi
if ! result=$(helper ensure); then
    save shortcut_status 'FAILED'
    save shortcut_error SHORTCUT_CREATE_FAILED
    printf '%s\n' SHORTCUT_CREATE_FAILED >&2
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
