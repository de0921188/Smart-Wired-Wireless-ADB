#!/system/bin/sh
set -eu
umask 077

mod=/data/adb/modules/smart_wired_wireless_adb
ram=/dev/smart_adb_runtime
state=/data/adb/smart_wired_wireless_adb
busybox=/data/adb/ksu/bin/busybox

# The official installer calls this after publishing the live directory.
cd "$mod"
[ ! -e disable ] && [ ! -e remove ] && [ -r webroot/index.html ] || exit 1
mkdir -p "$ram"
# Open a known descriptor so the replacement daemon cannot inherit this lock.
exec 9>"$ram/activation.lock"
"$busybox" flock -n -x 9 || {
    printf '%s\n' '! Another hot activation is already running' >&2
    exit 1
}

# Stop only this module's previous workers. The flock parents release their
# locks when the workers exit. The timer and pause state belong to this boot.
is_worker() {
    # Use a named header: several Toybox builds output a blank padded header
    # even with ARGS=, which would pollute the exact command-line comparison.
    signature=$(/system/bin/toybox ps -p "$1" -o ARGS 2>/dev/null |
        /system/bin/toybox sed '1d')
    signature=${signature#/system/bin/}
    case "$signature" in
        "sh $mod/service.sh --locked"|"sh $mod/service.sh --locked --hot-install"|\
        "sh $mod/wifi-events.sh --locked") return 0 ;;
        *) return 1 ;;
    esac
}

workers=
for pid in $(/system/bin/toybox ps -A -o PID,ARGS | "$busybox" awk -v module="$mod" '
    ($2 == "sh" || $2 == "/system/bin/sh") &&
    ($3 == module "/service.sh" || $3 == module "/wifi-events.sh") &&
    $4 == "--locked" { print $1 }
'); do
    is_worker "$pid" || continue
    workers="$workers $pid"
    kill -TERM "$pid" 2>/dev/null || true
done
/system/bin/log -t SmartAdbHotInstall "Prior monitoring PIDs:${workers:- none}"

if [ -n "$workers" ]; then
    # Some Android shells catch TERM while running their loop.
    sleep 3
    for pid in $workers; do
        is_worker "$pid" || continue
        kill -KILL "$pid" || exit 1
    done
fi

# Let child commands finish and release their inherited locks.
"$busybox" timeout 10 "$busybox" flock -x "$ram/service.lock" /system/bin/sh -c ':' || {
    /system/bin/log -t SmartAdbHotInstall 'Timed out waiting for the prior background service' >&2
    exit 1
}
"$busybox" timeout 5 "$busybox" flock -x "$state/wifi-events.lock" /system/bin/sh -c ':' || {
    /system/bin/log -t SmartAdbHotInstall 'Timed out waiting for the prior Wi-Fi monitor' >&2
    exit 1
}
rm -f "$ram/alive" "$ram/wifi"
"$busybox" nohup "$busybox" setsid /system/bin/sh "$mod/service.sh" --hot-install \
    </dev/null >"$ram/hotinstall-service.log" 2>/dev/null 9>&- &
/system/bin/log -t SmartAdbHotInstall "Replacement launcher PID: $!"
printf '%s\n' '- WebUI is active; background startup and shortcut setup scheduled'
