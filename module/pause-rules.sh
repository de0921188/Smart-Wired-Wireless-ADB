#!/system/bin/sh
# Sourced under the shared control lock, after USB helpers.
pause_cancel() {
    case "$1" in
        tls) rm -f "$ram/pause_tls" "$ram/tls_closed";;
        tcp) rm -f "$ram/pause_tcp" "$ram/tcp_closed";;
    esac
}
pause_wireless() {
    pause_active=0
    mode=$(setting wireless_pause_mode off)
    tls_context=0 tcp_context=0
    channel_context tls "$mode" || tls_context=$?
    channel_context tcp "$mode" || tcp_context=$?
    if [ "$tls_context" = 2 ] || [ "$tcp_context" = 2 ]; then
        [ ! -e "$ram/context_active" ] || pause_active=1
        return 0
    fi
    if [ "$tls_context" = 0 ] || [ "$tcp_context" = 0 ]; then
        if [ ! -e "$ram/context_active" ]; then
            log_event "遊戲或橫屏暫停"
            touch "$ram/context_active"
            rm -f "$ram/tls_enter" "$ram/tcp_enter"
        fi
        if [ "$tls_context" = 0 ] && [ ! -e "$ram/tls_enter" ]; then
            original_tls=$(settings get global adb_wifi_enabled)
            case "$original_tls" in 0|1) ;; *) return 1;; esac
            printf '%s\n' "$original_tls" > "$ram/original_tls"
            printf '%s\n' "$(read_value timer_boot):$(read_value timer_uptime):$(read_value deadline)" > "$ram/pause_timer"
            [ "$original_tls" != 1 ] || touch "$ram/pause_tls"
            touch "$ram/tls_enter"
        fi
        if [ "$tcp_context" = 0 ] && [ ! -e "$ram/tcp_enter" ]; then
            original_tcp=$(getprop service.adb.tcp.port)
            if [ "${original_tcp:-0}" -gt 0 ]; then echo "$original_tcp" > "$ram/pause_tcp"; fi
            touch "$ram/tcp_enter"
        fi
        if [ "$tls_context" = 0 ] && [ -e "$ram/pause_tls" ]; then
            actual_tls=$(settings get global adb_wifi_enabled 2>/dev/null)
            if [ "$actual_tls" = 1 ] && [ -e "$ram/tls_closed" ]; then
                pause_cancel tls
                save pause_error TLS_PAUSE_OVERRIDDEN
            else
                [ "$actual_tls" = 0 ] || radio 0
                touch "$ram/tls_closed"
            fi
        fi
        if [ "$tcp_context" = 0 ] && [ -e "$ram/pause_tcp" ]; then
            actual_tcp=$(getprop service.adb.tcp.port)
            if [ "${actual_tcp:-0}" -gt 0 ] && [ -e "$ram/tcp_closed" ]; then
                pause_cancel tcp
                save pause_error TCP_PAUSE_OVERRIDDEN
            else
                if [ "${actual_tcp:-0}" != 0 ] || [ ! -e "$ram/tcp_closed" ]; then tcp_apply 0; fi
                touch "$ram/tcp_closed"
            fi
        fi
    fi
    if [ -e "$ram/context_active" ]; then
        # Runtime suspension never overwrites the user's configured TCP port.
        if [ "$tcp_context" = 1 ] && [ -r "$ram/pause_tcp" ]; then
            read -r original_tcp < "$ram/pause_tcp"
            if [ -r "$ram/profile_tcp" ] && [ "$(network_profile)" != tcp ] && [ "$(network_profile)" != both ]; then
                read -r original_tcp managed < "$ram/profile_tcp"
                rm -f "$ram/profile_tcp"
            fi
            tcp_apply "$original_tcp"
            pause_cancel tcp
        fi
        if [ "$tls_context" = 1 ] && [ -e "$ram/pause_tls" ]; then
            read -r original_timer < "$ram/pause_timer"
            current_timer="$(read_value timer_boot):$(read_value timer_uptime):$(read_value deadline)"
            allow=1
            if [ "$original_timer" != "$current_timer" ]; then allow=0; fi
            if [ "$end" -gt 0 ] && [ "$now" -ge "$end" ]; then allow=0; fi
            if [ "$(setting automatic 1)" = 1 ] && [ "$link_state" != connected ]; then allow=0; fi
            if [ "$(setting automatic 1)" = 1 ] && ! trusted_now; then allow=0; fi
            if [ "$allow" = 1 ]; then radio 1; fi
            pause_cancel tls
        fi
        if [ "$tls_context" = 1 ] && [ -e "$ram/tls_enter" ]; then
            read -r original_tls < "$ram/original_tls"
            if [ "$original_tls" = 0 ] && [ "$(settings get global adb_wifi_enabled)" = 0 ] && [ "$session" = "$(read_value link_session)" ]; then pause_link; fi
            rm -f "$ram/tls_enter" "$ram/original_tls" "$ram/pause_timer"
        fi
        if [ "$tcp_context" = 1 ]; then rm -f "$ram/tcp_enter"; fi
        if [ "$tls_context" = 0 ] && [ "$tcp_context" = 0 ]; then pause_active=1; fi
        if [ "$tls_context" = 1 ] && [ "$tcp_context" = 1 ]; then
            log_event "遊戲或橫屏暫停結束"
            rm -f "$ram/context_active"
            save pause_error ''
        fi
    fi
}
