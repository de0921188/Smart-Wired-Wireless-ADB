#!/system/bin/sh
# Sourced by control.sh while holding the module's exclusive lock.
log_event() {
    printf '%s %s\n' "$(date '+%m-%d %H:%M:%S')" "$1" >> "$state/events"
    tail -100 "$state/events" > "$state/events.new"
    mv "$state/events.new" "$state/events"
}
emit() { printf '%s\t' "$1"; printf '%s' "$2" | /data/adb/ksu/bin/busybox base64 | tr -d '\n'; printf '\n'; }
timer_hold() {
    # Kernel timeouts use nanoseconds and bound the hold if the daemon exits.
    [ -w /sys/power/wake_lock ] || { echo '核心不支援限時計時喚醒' >&2; return 1; }
    echo "smart_wired_wireless_adb_timer $(($1 + 30))000000000" > /sys/power/wake_lock
}
timer_release() {
    if [ -w /sys/power/wake_unlock ]; then
        echo smart_wired_wireless_adb_timer > /sys/power/wake_unlock 2>/dev/null || true
    fi
}
trusted_now() {
    [ -n "$network" ] && [ -f "$state/ssids" ] && grep -Fxq -- "$network" "$state/ssids"
}
usb_set() {
    if ! output=$(settings put global adb_enabled "$1" 2>&1); then
        printf '%s\n' "$output" >&2
        save usb_error "$output"
        log_event 'USB 偵錯操作失敗，等待重試'
        return 1
    fi
    if [ "$(settings get global adb_enabled 2>/dev/null)" != "$1" ]; then
        save usb_error 'USB 偵錯開關驗證失敗'
        log_event 'USB 偵錯開關驗證失敗，等待重試'
        return 1
    fi
    save usb_error ''
    log_event "USB=$1"
}
tcp_set() {
    setprop service.adb.tcp.port "$1"
    setprop ctl.restart adbd
    save tcp_port "$1"
    log_event "TCP=$1"
}
network=$(ssid)
end=${end:-0}
if [ "$end" -gt 0 ] && [ -n "$(read_value timer_boot)" ]; then
    if [ "$(read_value timer_boot)" != "$(cat /proc/sys/kernel/random/boot_id)" ]; then
        end=1
    else
        uptime=$(cut -d. -f1 /proc/uptime)
        end=$((now + $(read_value timer_uptime) - uptime))
    fi
fi
# Convert the original single access-point rule only when its identity is known.
if [ ! -e "$state/ssids" ] && [ -n "$trusted" ] && [ "$(ap)" = "$trusted" ] && [ -n "$network" ]; then
    save ssids "$network"
fi
setting() { value=$(read_value "$1"); printf '%s' "${value:-$2}"; }
case "$1" in
    release_wake)
        timer_release
        exit ;;
    boot)
        save previous pending
        save runtime_active "$(setting boot_start 1)"
        if [ "$(setting boot_start 1)" = 1 ] && [ -n "$(read_value tcp_port)" ]; then
            tcp_set "$(read_value tcp_port)"
        fi
        exit ;;
    enable)
        save deadline 0
        timer_release
        radio 1
        log_event '手動開啟 TLS 無線偵錯'
        exit ;;
    add_ssid)
        target=$(printf '%s' "${2:-}" | /data/adb/ksu/bin/busybox base64 -d)
        [ -n "$target" ] && [ "$(printf '%s' "$target" | wc -l)" -eq 0 ]
        { cat "$state/ssids" 2>/dev/null || true; printf '%s\n' "$target"; } | sort -u > "$state/ssids.new"
        mv "$state/ssids.new" "$state/ssids"
        save previous pending
        exit ;;
    trust)
        [ -n "$network" ] || { echo '目前沒有連線的 Wi-Fi 名稱' >&2; exit 1; }
        { cat "$state/ssids" 2>/dev/null || true; printf '%s\n' "$network"; } | sort -u > "$state/ssids.new"
        mv "$state/ssids.new" "$state/ssids"
        save previous pending
        log_event '已新增信任 Wi-Fi'
        exit ;;
    remove_ssid)
        target=$(printf '%s' "${2:-}" | /data/adb/ksu/bin/busybox base64 -d)
        grep -Fxv -- "$target" "$state/ssids" > "$state/ssids.new" || true
        mv "$state/ssids.new" "$state/ssids"
        save previous pending
        exit ;;
    config)
        if [ "${2:-}" = locale ]; then
            case "${3:-}" in system|en|zh-CN|zh-Hant) save locale "$3"; exit ;; *) exit 2 ;; esac
        fi
        case "${2:-}" in automatic|boot_start|usb_auto_on|usb_auto_off|auto_copy) ;; *) exit 2 ;; esac
        case "${3:-}" in 0|1) ;; *) exit 2 ;; esac
        save "$2" "$3"
        case "$2" in
            automatic) save previous pending ;;
            usb_auto_on|usb_auto_off) save usb_link pending ;;
        esac
        exit ;;
    tcp)
        case "${2:-}" in ''|*[!0-9]*) exit 2 ;; esac
        [ "$2" -eq 0 ] || { [ "$2" -ge 1024 ] && [ "$2" -le 65535 ]; }
        tcp_set "$2"
        exit ;;
    usb)
        case "${2:-}" in 0|1) usb_set "$2" ;; *) exit 2 ;; esac
        exit ;;
    keys)
        if [ -f /data/misc/adb/adb_keys ]; then
            while IFS=' ' read -r key comment; do
                [ -n "$key" ] || continue
                fp=$(printf '%s' "$key" | /data/adb/ksu/bin/busybox base64 -d | md5sum | cut -d' ' -f1)
                flag=0
                if grep -Fxq "$fp" "$state/keys" 2>/dev/null; then flag=1; fi
                emit "$fp:$flag" "$comment"
            done < /data/misc/adb/adb_keys
        fi
        exit ;;
    key_all)
        case "${2:-}" in 0|1) ;; *) exit 2 ;; esac
        : > "$state/keys.new"
        if [ "$2" = 1 ] && [ -f /data/misc/adb/adb_keys ]; then
            while IFS=' ' read -r key comment; do
                [ -n "$key" ] || continue
                printf '%s' "$key" | /data/adb/ksu/bin/busybox base64 -d | md5sum | cut -d' ' -f1 >> "$state/keys.new"
            done < /data/misc/adb/adb_keys
        fi
        mv "$state/keys.new" "$state/keys"
        save usb_link pending
        exit ;;
    key)
        case "${2:-}" in ''|*[!a-f0-9]*) exit 2 ;; esac
        [ "${#2}" -eq 32 ]
        touch "$state/keys"
        if grep -Fxq "$2" "$state/keys"; then
            grep -Fxv "$2" "$state/keys" > "$state/keys.new" || true
        else
            { cat "$state/keys"; printf '%s\n' "$2"; } > "$state/keys.new"
        fi
        mv "$state/keys.new" "$state/keys"
        save usb_link pending
        exit ;;
    networks)
        cmd wifi list-networks
        printf '\n'
        cmd wifi list-scan-results
        exit ;;
    snapshot)
        if [ "$(setting runtime_active 1)" = 0 ]; then
            save runtime_active 1
            save previous pending
        fi
        emit locale "$(setting locale system)"
        emit wifi "$(settings get global adb_wifi_enabled 2>/dev/null)"
        emit usb "$(settings get global adb_enabled 2>/dev/null)"
        emit tls "$(getprop service.adb.tls.port)"
        emit tcp "$(getprop service.adb.tcp.port)"
        emit current "$network"
        emit trusted "$(read_value ssids)"
        emit remaining "$((end > now ? end - now : 0))"
        emit timer_active "$(read_value deadline)"
        emit automation_error "$(read_value radio_error)$(read_value usb_error)"
        for item in automatic boot_start auto_copy; do emit "$item" "$(setting "$item" 1)"; done
        for item in usb_auto_on usb_auto_off; do emit "$item" "$(setting "$item" 0)"; done
        emit ip "$(ip -4 -o addr show wlan0 | awk '{print $4}' | cut -d/ -f1)"
        emit tailscale_ip "$(ip -4 -o addr show tailscale0 2>/dev/null | awk '{print $4}' | cut -d/ -f1)"
        emit heartbeat "$(read_value heartbeat)"
        emit events "$(read_value events)"
        emit last_trigger "$(read_value last_trigger)"
        emit model "$(getprop ro.product.model)"
        emit android "$(getprop ro.build.version.release)"
        emit listener "$(ss -ltn 2>/dev/null)"
        exit ;;
    tick)
        save heartbeat "$now"
        if [ "$end" -gt 0 ]; then
                if [ "$now" -ge "$end" ]; then
                    radio 0
                    timer_release
                    save previous "$network"
                    save deadline 0
                    log_event '限時結束，已關閉 TLS 無線偵錯'
                else
                    timer_hold "$((end - now))"
                fi
        elif [ "$(setting runtime_active 1)" = 1 ]; then
            if [ "$automatic" = 1 ] && [ "$network" != "$(read_value previous)" ]; then
                if trusted_now; then radio 1; else radio 0; fi
                save previous "$network"
                save last_trigger "$(date '+%m-%d %H:%M:%S') $network"
                log_event '已套用信任 Wi-Fi 規則'
            fi
        fi
        if [ "$(setting runtime_active 1)" = 1 ]; then
            # Use the USB manager's physical link state, independent of ADB mode.
            link=$(dumpsys usb 2>/dev/null | awk '/^[[:space:]]*(connected|mConnected)=/ {sub(/.*=/,""); gsub(/[[:space:]]/,""); print; exit}')
            if [ -n "$link" ] && [ "$link" != "$(read_value usb_link)" ]; then
                if [ "$link" = true ] && [ "$(setting usb_auto_on 0)" = 1 ]; then
                    if [ -f /data/misc/adb/adb_keys ]; then
                        while IFS=' ' read -r key comment; do
                            fp=$(printf '%s' "$key" | /data/adb/ksu/bin/busybox base64 -d | md5sum | cut -d' ' -f1)
                            if grep -Fxq "$fp" "$state/keys" 2>/dev/null; then usb_set 1; break; fi
                        done < /data/misc/adb/adb_keys
                    fi
                elif [ "$link" = false ] && [ "$(setting usb_auto_off 0)" = 1 ]; then usb_set 0
                fi
                save usb_link "$link"
            fi
        fi
        exit ;;
esac
