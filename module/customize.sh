#!/system/bin/sh
busybox=/data/adb/ksu/bin/busybox
migration_lock=/data/adb/smart_wired_wireless_adb-migration.lock
if ! "$busybox" flock -x "$migration_lock" /system/bin/sh "$MODPATH/migrate.sh"; then
    abort "Smart Wired & Wireless ADB settings migration failed"
fi
ui_print "- Smart Wired & Wireless ADB settings ready"