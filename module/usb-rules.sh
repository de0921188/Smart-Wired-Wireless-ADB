#!/system/bin/sh
# Sourced under the control lock. Only runtime ownership lives in RAM.
ram=/dev/smart_adb_runtime
mkdir -p "$ram"
usb_mode() {
    mode=$(read_value usb_mode)
    if [ -z "$mode" ]; then
        mode=off
        [ "$(setting usb_auto_on 0)" != 1 ] || mode=trusted
    fi
    printf '%s' "$mode"
}
trusted_key() {
    [ -r /data/misc/adb/adb_keys ] && [ -r "$state/keys" ] || return 1
    while IFS=' ' read -r key comment; do
        [ -n "$key" ] || continue
        fp=$(printf '%s' "$key" | /data/adb/ksu/bin/busybox base64 -d | md5sum | cut -d' ' -f1)
        if grep -Fxq "$fp" "$state/keys"; then return 0; fi
    done < /data/misc/adb/adb_keys
    return 1
}
usb_desired() {
    case "$(usb_mode)" in any) return 0;; trusted) trusted_key;; *) return 1;; esac
}
usb_current() { settings get global adb_enabled 2>/dev/null; }
usb_change() { [ "$(usb_current)" = "$1" ] || usb_set "$1"; }
usb_udc_enumerated() {
    for node in /sys/class/udc/*/state; do
        [ -r "$node" ] && read -r udc_state < "$node" || continue
        case "$udc_state" in default|addressed|configured) return 0;; esac
    done
    return 1
}
usb_link_status() {
    # A Type-C port can be connected and have a data role even on a charger.
    # Require gadget enumeration, not the port role or the USB power signal.
    dumpsys usb 2>/dev/null | awk '
        /^[[:space:]]*device_manager=/ {section="gadget"; next}
        /^[[:space:]]*port_manager=/ {section="port"; next}
        section=="gadget" && /^[[:space:]]*(connected|configured)=true[[:space:]]*$/ {data=1}
        section=="port" && /^[[:space:]]*connected=(true|false)[[:space:]]*$/ && !seen {
            sub(/.*=/,""); gsub(/[[:space:]]/,""); attached=$0; seen=1
        }
        END {print (seen ? attached : "unknown"), (data ? "true" : "false")}'
}
unlocked() {
    value=$(dumpsys window policy 2>/dev/null | awk '/mIsShowing=/ {sub(/.*mIsShowing=/,"");print $1;exit}')
    [ "$value" = false ]
}
get_game_list() {
    if [ -f "$state/game_list" ]; then cat "$state/game_list"; else
        printf '%s\n' com.tencent.tmgp.sgame com.tencent.tmgp.pubgmhd com.tencent.tmgp.dfm com.tencent.mf.uam com.tencent.tmgp.cod com.tencent.tmgp.codev com.tencent.tmgp.cf
    fi
}
pause_context() {
    rotation_known=1
    landscape=0
    case "${1:-off}" in
        off) return 1;;
        landscape)
            rotation=$(dumpsys window displays 2>/dev/null || true)
            case "$rotation" in *mCurrentRotation=ROTATION_90*|*mCurrentRotation=ROTATION_270*) landscape=1; [ -s "$state/landscape_exclude" ] || return 0;;
                *mCurrentRotation=ROTATION_0*|*mCurrentRotation=ROTATION_180*) ;;
                *) rotation_known=0;; esac;;
    esac
    foreground=$(dumpsys activity activities 2>/dev/null | awk '/topResumedActivity=/ {for(i=1;i<=NF;i++)if($i ~ /\//){split($i,a,"/");print a[1];exit}}')
    [ -n "$foreground" ] || return 2
    if get_game_list | grep -Fxq -- "$foreground"; then return 0; fi
    if [ "$landscape" = 1 ] && ! grep -Fxq -- "$foreground" "$state/landscape_exclude"; then return 0; fi
    [ "$rotation_known" = 1 ] || return 2
    return 1
}
usb_rules() {
    set -- $(usb_link_status)
    link=${1:-unknown}
    data=${2:-false}
    case "$link" in true|false) ;; *) return 0;; esac
    old=$(read_value usb_link)
    if [ "$link" = false ]; then
        rm -f "$ram/owned_pause" "$ram/manual" "$ram/mtp_done" "$ram/mtp_retry" "$ram/usb_data_seen"
        if [ "$old" != false ]; then
            [ "$(setting usb_auto_off 0)" != 1 ] || usb_change 0
            save usb_link false
        fi
        return 0
    fi
    if [ ! -e "$ram/usb_data_seen" ]; then
        if [ "$data" != true ] && ! usb_udc_enumerated; then return 0; fi
        if [ "$old" = true ] && [ ! -e "$ram/manual" ]; then old=pending; fi
        touch "$ram/usb_data_seen"
    fi
    if [ "$old" != true ]; then
        rm -f "$ram/manual" "$ram/owned_pause" "$ram/mtp_done" "$ram/mtp_retry"
    fi
    # The manual override lasts until a physical unplug.
    if [ ! -e "$ram/manual" ]; then
        usb_context=0
        pause_context "$(setting usb_pause_mode off)" || usb_context=$?
        if [ "$usb_context" = 0 ]; then
            if [ -e "$ram/owned_pause" ] && [ "$(usb_current)" = 1 ]; then
                touch "$ram/manual"
                rm -f "$ram/owned_pause"
                save usb_error USB_PAUSE_OVERRIDDEN
                return 0
            fi
            if [ "$(usb_current)" = 1 ]; then
                usb_change 0
                touch "$ram/owned_pause"
            fi
        elif [ "$usb_context" = 1 ]; then
            if [ -e "$ram/owned_pause" ]; then
                usb_change 1
                rm -f "$ram/owned_pause"
            elif [ "$old" != true ] && usb_desired; then usb_change 1
            fi
        fi
    fi
    if [ "$(setting usb_auto_mtp 0)" = 1 ] && [ ! -e "$ram/mtp_done" ]; then
        if [ "$(setting usb_mtp_unlock 1)" != 1 ] || unlocked; then
            functions=$(svc usb getFunctions 2>&1)
            case ",$functions," in *,mtp,*) touch "$ram/mtp_done"; save mtp_error ''; [ "$old" = true ] || save usb_link true; return 0;; esac
            retry=0
            [ ! -r "$ram/mtp_retry" ] || read -r retry < "$ram/mtp_retry"
            if [ "$now" -ge "$retry" ]; then
                if output=$(svc usb setFunctions mtp 2>&1); then
                    functions=$(getprop sys.usb.state)
                    # Asynchronous switching is checked on the next pass as well.
                    if [ -z "$functions" ]; then functions=$(svc usb getFunctions 2>&1); fi
                    case ",$functions," in *,mtp,*) touch "$ram/mtp_done"; save mtp_error '';;
                        *) save mtp_error MTP_PENDING;; esac
                else save mtp_error "$output"
                fi
                printf '%s\n' "$((now+15))" > "$ram/mtp_retry"
            fi
        fi
    fi
    [ "$old" = true ] || save usb_link true
    return 0
}
