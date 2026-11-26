#!/system/bin/sh
busybox=/data/adb/ksu/bin/busybox
migration_lock=/data/adb/smart_wired_wireless_adb-migration.lock
if ! "$busybox" flock -x "$migration_lock" /system/bin/sh "$MODPATH/migrate.sh"; then
    abort "Smart Wired & Wireless ADB settings migration failed"
fi
ui_print "- Smart Wired & Wireless ADB settings ready"
if shortcut_result=$(sh "$MODPATH/shortcut.sh" install 2>&1); then
    ui_print "- WebUI desktop shortcut: $shortcut_result"
else
    ui_print "- Shortcut unavailable; retry from WebUI Settings after unlock"
fi