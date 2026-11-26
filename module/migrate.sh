#!/system/bin/sh
set -eu
umask 077
legacy_state=/data/adb/adbx_webui
legacy_module=/data/adb/modules/adbx_webui
state=/data/adb/smart_wired_wireless_adb
backups=/data/adb/smart_wired_wireless_adb-backups

if [ ! -d "$legacy_state" ] && [ ! -d "$legacy_module" ]; then
    exit 0
fi

# Serialize against the previous module while taking a consistent snapshot.
mkdir -p "$legacy_state"
if [ "${1:-}" != --locked ]; then
    exec /data/adb/ksu/bin/busybox flock -x "$legacy_state/lock" /system/bin/sh "$0" --locked
fi

backup="$backups/$(date +%Y%m%d-%H%M%S)-$$"
mkdir -p "$backup"
cp -a "$legacy_state" "$backup/settings"
if [ -d "$legacy_module" ]; then
    cp -a "$legacy_module" "$backup/module"
fi

if [ ! -d "$state" ]; then
    pending="$state.migrating-$$"
    mkdir "$pending"
    cp -a "$legacy_state/." "$pending/"
    rm -f "$pending/lock"
    mv "$pending" "$state"
fi

if [ -d "$legacy_module" ]; then
    # Its previous uninstaller would switch off debugging during removal.
    # The complete old module and settings have already been backed up.
    printf '#!/system/bin/sh\n# Settings migrated to smart_wired_wireless_adb.\nexit 0\n' > "$legacy_module/uninstall.sh"
    touch "$legacy_module/disable"
    touch "$legacy_module/remove"
fi
