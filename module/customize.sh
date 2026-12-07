#!/system/bin/sh
busybox=/data/adb/ksu/bin/busybox
migration_lock=/data/adb/smart_wired_wireless_adb-migration.lock
if ! "$busybox" flock -x "$migration_lock" /system/bin/sh "$MODPATH/migrate.sh"; then
    abort "Smart Wired & Wireless ADB settings migration failed"
fi
ui_print "- Smart Wired & Wireless ADB settings ready"
if [ "${KSU_HAS_HOT_INSTALL:-false}" = true ]; then
    export MODULE_HOT_INSTALL_REQUEST=true
    export MODULE_HOT_RUN_SCRIPT=hotinstall.sh
    ui_print "- Hot install requested; WebUI shortcut setup follows activation"
    return 0
fi

ui_print "- Activation and desktop shortcut setup will follow the next boot"
