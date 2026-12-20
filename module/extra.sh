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
    [ -n "$network" ] && [ -f "$state/ssids" ] && grep -Fxq -- "$network" "$state/ssids" || return 1
    allowed=$(read_value "$(profile_key)_aps")
    [ -z "$allowed" ] || printf '%s\n' "$allowed" | grep -Fxiq -- "$bssid"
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
# Match the local port and owner, not another process on the same port.
adb_ports() {
    daemon=$(pidof adbd 2>/dev/null) || return 0
    daemon=${daemon%% *}
    if [ -r "/proc/$daemon/net/tcp" ] && [ -r "/proc/$daemon/fd" ]; then
        # Match the daemon's socket inodes with IPv4/IPv6 LISTEN rows.
        ls -l "/proc/$daemon/fd" 2>/dev/null | /data/adb/ksu/bin/busybox awk '
            FILENAME=="-" && /socket:\[/ {gsub(/[^0-9]/,"",$NF); owned[$NF]=1; next}
            $4=="0A" && $10 in owned {
                split($2,a,":"); print ("0x" a[2])+0
            }' - "/proc/$daemon/net/tcp" "/proc/$daemon/net/tcp6" 2>/dev/null && return 0
    fi
    ss -ltnp 2>/dev/null | awk '/"adbd"/ {n=split($4,p,":"); print p[n]}'
}
port_open() { adb_ports | grep -Fxq -- "$1"; }
tcp_apply() {
    old=$(getprop service.adb.tcp.port)
    case "$old" in ''|-1) old=0 ;; esac
    if [ "$old" != "$1" ] || { [ "$1" != 0 ] && ! port_open "$1"; }; then
        setprop service.adb.tcp.port "$1" || return 1
        setprop ctl.restart adbd || return 1
        attempts=0
        while [ "$attempts" -lt 6 ]; do
            if [ "$1" = 0 ]; then
                if ! port_open "$old"; then break; fi
            elif port_open "$1"; then break
            fi
            sleep 1
            attempts=$((attempts + 1))
        done
        if [ "$attempts" = 6 ]; then
            save tcp_error TCP_LISTENER_TIMEOUT
            echo TCP_LISTENER_TIMEOUT >&2
            return 1
        fi
    fi
    save tcp_error ''
}
tcp_switch() {
    rollback_port=$(getprop service.adb.tcp.port)
    case "$rollback_port" in ''|-1) rollback_port=0;; esac
    if tcp_apply "$1"; then return 0; fi
    if tcp_apply "$rollback_port"; then
        save tcp_error TCP_RESTORED
        log_event 'TCP 切換失敗，已回復原埠'
    else
        save tcp_error TCP_ROLLBACK_FAILED
        log_event 'TCP 還原失敗'
    fi
    return 1
}
tcp_set() {
    tcp_switch "$1" || return 1
    save tcp_port "$1"
    if [ "$1" != 0 ]; then save last_tcp_port "$1"; fi
}
network=''
link_state=unknown
session=''
if [ "$1" != tick ] || [ "${2:-all}" != usb ]; then
sample_wifi() {
    if [ -r /dev/smart_adb_runtime/wifi ]; then
        {
            read -r stamp
            read -r elapsed rest < /proc/uptime
            if [ "$((${elapsed%%.*} - stamp))" -le 30 ]; then cat; return; fi
        } < /dev/smart_adb_runtime/wifi
    fi
    cmd wifi status 2>/dev/null || true
}
if [ "$1" = tick ] && [ ! -e /dev/smart_adb_runtime/fast ] && [ ! -e /dev/smart_adb_runtime/link_changed ]; then wifi_status=$(sample_wifi); else wifi_status=$(cmd wifi status 2>/dev/null || true); fi
bssid=$(printf '%s\n' "$wifi_status" | sed -n 's/.* BSSID: \([0-9a-fA-F:]\{17\}\),.*/\1/p' | head -1)
network=$(printf '%s\n' "$wifi_status" | sed -n 's/^Wifi is connected to "\(.*\)"$/\1/p' | head -1)
link_state=unknown
if [ -n "$network" ]; then link_state=connected
elif printf '%s\n' "$wifi_status" | grep -Eq '^Wifi is (disabled|not connected|disconnected)'; then link_state=disconnected
fi
carrier=$(cat /sys/class/net/wlan0/carrier_changes 2>/dev/null || true)
interface_id=$(cat /sys/class/net/wlan0/ifindex 2>/dev/null || true)
network_mark=$(/system/bin/ip rule show 2>/dev/null | awk '/fwmark/ && /lookup wlan0/ && !/fwmark 0x0\// {for(i=1;i<NF;i++) if($i=="fwmark"){print $(i+1);exit}}')
session="$link_state:$interface_id:$network_mark:$carrier:$(read_value wifi_generation):$network"
fi
profile_key() { printf 'network_%s' "$(printf '%s' "$network" | sha256sum | cut -d' ' -f1)"; }
network_profile() {
    if trusted_now; then setting "$(profile_key)" default; else printf default; fi
}
recover_wireless_daemon() {
    # Some USB gadget implementations stop the shared adbd on USB disable.
    # Restart only a stopped daemon with a wireless transport already authorized.
    [ "$link_state" = connected ] && [ "$(getprop init.svc.adbd)" = stopped ] || return 0
    tls_enabled=$(settings get global adb_wifi_enabled 2>/dev/null)
    tls_ready=$(getprop persist.adb.tls_server.enable)
    case "$tls_enabled:$tls_ready" in
        1:1|0:0|0:) ;;
        *) return 0 ;; # Let Android finish applying its TLS setting.
    esac

    configured_tcp=$(setting tcp_port 0)
    live_tcp=$(getprop service.adb.tcp.port)
    tcp_enabled=0
    if [ "${live_tcp:-0}" -gt 0 ] && {
        [ "$live_tcp" = "$configured_tcp" ] ||
        { { [ "${profile:-default}" = tcp ] || [ "${profile:-default}" = both ]; } && [ "$live_tcp" = "${profile_port:-$(setting last_tcp_port 5555)}" ]; }
    }; then tcp_enabled=1; fi
    [ "$tls_ready" = 1 ] || [ "$tcp_enabled" = 1 ] || return 0

    read -r daemon_uptime unused < /proc/uptime
    daemon_uptime=${daemon_uptime%%.*}
    retry=0
    [ ! -r "$ram/adbd_retry" ] || read -r retry < "$ram/adbd_retry"
    [ "$daemon_uptime" -ge "$retry" ] || return 0
    # USB init can issue a second stop immediately after a property transition.
    # Debounce and permit a single quick retry, then impose the normal cooldown.
    sleep 1
    [ "$(getprop init.svc.adbd)" = stopped ] || return 0
    [ "$(settings get global adb_wifi_enabled 2>/dev/null)" = "$tls_enabled" ] || return 0
    [ "$(getprop service.adb.tcp.port)" = "$live_tcp" ] || return 0
    if [ "${end:-0}" -gt 0 ] && [ "$(date +%s)" -ge "$end" ]; then return 0; fi
    previous_try=0
    if [ -r "$ram/adbd_last" ]; then read -r previous_try < "$ram/adbd_last"; fi
    cooldown=2
    if [ "$((daemon_uptime-previous_try))" -lt 15 ]; then cooldown=15; fi
    echo "$daemon_uptime" > "$ram/adbd_last"
    echo "$((daemon_uptime+cooldown))" > "$ram/adbd_retry"
    if setprop ctl.start adbd; then
        log_event '無線 ADB 服務已停止，已要求系統恢復監聽'
    else
        log_event '無線 ADB 服務恢復失敗，等待重試'
    fi
}
remember_link() { save previous "$network"; save link_session "$session"; }
pause_link() { remember_link; save paused_session "$session"; }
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
if [ "$1" = boot ] && [ ! -e "$state/ssids" ] && [ -n "$trusted" ] && [ "$(ap)" = "$trusted" ] && [ -n "$network" ]; then
    save ssids "$network"
fi
setting() { value=$(read_value "$1"); printf '%s' "${value:-$2}"; }
 . "${0%/*}/usb-rules.sh"
 . "${0%/*}/pause-rules.sh"
 . "${0%/*}/policy.sh"
case "$1" in
    release_wake)
        timer_release
        exit ;;
    boot)
        boot_id=$(cat /proc/sys/kernel/random/boot_id)
        [ "$(read_value initialized_boot)" != "$boot_id" ] || exit 0
        save paused_session ""
        save previous pending
        save runtime_active "$(setting boot_start 1)"
        if [ "$(setting boot_start 1)" = 1 ] && [ -n "$(read_value tcp_port)" ] && [ ! -e "$ram/context_active" ]; then
            tcp_set "$(read_value tcp_port)"
        fi
        save initialized_boot "$boot_id"
        exit ;;
    resume_monitor)
        configured_tcp=$(read_value tcp_port)
        if [ "${end:-0}" -eq 0 ] && [ ! -e "$ram/context_active" ] &&
            [ ! -e "$ram/pause_tcp" ] && [ "${configured_tcp:-0}" -gt 0 ]; then
            tcp_apply "$configured_tcp" || exit 1
        fi
        save runtime_active 1
        save previous pending
        exit ;;
    enable)
        save deadline 0
        timer_release
        pause_cancel tls
        radio 1
        save paused_session ""
        save reason manual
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
        removed_key=$(printf '%s' "$target" | sha256sum | cut -d' ' -f1)
        rm -f "$state/network_$removed_key" "$state/network_${removed_key}_aps"
        grep -Fxv -- "$target" "$state/ssids" > "$state/ssids.new" || true
        mv "$state/ssids.new" "$state/ssids"
        rm -f "$state/network_${removed_key}_options" "$state/network_${removed_key}_seen"
        save previous pending
        exit ;;
    set_game_list|landscape_exclude)
        raw=$(printf '%s' "${2:-}" | /data/adb/ksu/bin/busybox base64 -d)
        [ "${#raw}" -le 8192 ] || exit 2
        printf '%s\n' "$raw" | awk 'NF && $0 !~ /^[A-Za-z][A-Za-z0-9_]*(\.[A-Za-z0-9_]+)+$/ {exit 1}' || exit 2
        if [ "$1" = set_game_list ]; then save game_list "$raw"; else save landscape_exclude "$raw"; fi
        exit ;;
    config)
        case "${2:-}" in
            usb_mode) case "${3:-}" in off|trusted|unlocked|confirm|any) save usb_mode "$3"; save usb_link pending; exit;; *) exit 2;; esac;;
            usb_pause_mode|wireless_pause_mode) case "${3:-}" in off|game|landscape) save "$2" "$3"; exit;; *) exit 2;; esac;;
        esac
        if [ "${2:-}" = locale ]; then
            case "${3:-}" in system|en|zh-CN|zh-Hant) save locale "$3"; exit ;; *) exit 2 ;; esac
        fi
        case "${2:-}" in automatic|boot_start|usb_auto_on|usb_auto_off|usb_auto_mtp|usb_mtp_unlock|auto_copy) ;; *) exit 2 ;; esac
        case "${3:-}" in 0|1) ;; *) exit 2 ;; esac
        if [ "$2" = automatic ] && [ "$3" = 0 ] && [ -r "$ram/profile_tcp" ]; then
            read -r prior managed < "$ram/profile_tcp"
            if [ -r "$ram/pause_tcp" ]; then
                pause_cancel tcp
                if [ "$prior" -gt 0 ]; then printf '%s\n' "$prior" > "$ram/pause_tcp"; touch "$ram/tcp_closed"; fi
            elif [ "$(getprop service.adb.tcp.port)" = "$managed" ]; then tcp_apply "$prior"; fi
            rm -f "$ram/profile_tcp"
        fi
        save "$2" "$3"
        # Enabling automation after a boot that skipped it must also activate
        # this boot's monitoring. Disabling boot_start still affects next boot.
        case "$2:$3" in
            automatic:1|boot_start:1)
                if [ "$(setting runtime_active 1)" != 1 ]; then
                    configured_tcp=$(read_value tcp_port)
                    if [ "${end:-0}" -eq 0 ] && [ ! -e "$ram/context_active" ] &&
                        [ ! -e "$ram/pause_tcp" ] && [ "${configured_tcp:-0}" -gt 0 ]; then
                        tcp_apply "$configured_tcp" || exit 1
                    fi
                    save runtime_active 1
                    save previous pending
                    log_event '已恢復本次自動化監測'
                fi ;;
        esac
        case "$2" in
            automatic) save previous pending ;;
            usb_auto_mtp) rm -f "$ram/mtp_done" "$ram/mtp_retry" ;;
            usb_auto_on|usb_auto_off) save usb_link pending ;;
        esac
        exit ;;
    tcp)
        case "${2:-}" in ''|*[!0-9]*) exit 2 ;; esac
        [ "$2" -eq 0 ] || { [ "$2" -ge 1024 ] && [ "$2" -le 65535 ]; }
        if [ "$2" != 0 ] && [ "$end" -gt 0 ]; then
            [ "${3:-}" = switch ] || { echo TIMER_ACTIVE >&2; exit 1; }
            # Verify the target before retiring the timed session.
            if ! tcp_apply "$2"; then tcp_apply 0; exit 1; fi
            if ! radio 0; then tcp_apply 0; exit 1; fi
            timer_release
            save deadline 0
            pause_link
            save reason switched
        fi
        tcp_set "$2" || exit 1
        pause_cancel tcp
        rm -f "$ram/profile_tcp"
        save tcp_manual_session "$session"
        exit ;;
    usb)
        case "${2:-}" in 0|1) usb_set "$2"; touch "$ram/manual"; rm -f "$ram/owned_pause" ;; *) exit 2 ;; esac
        exit ;;
    keys)
        sync_host_keys
        if [ -f /data/misc/adb/adb_keys ]; then
            while IFS=' ' read -r key comment; do
                [ -n "$key" ] || continue
                fp=$(printf '%s' "$key" | /data/adb/ksu/bin/busybox base64 -d | md5sum | cut -d' ' -f1)
                flag=0
                if grep -Fxq "$fp" "$state/keys" 2>/dev/null; then flag=1; fi
                sha=$(printf '%s' "$key" | /data/adb/ksu/bin/busybox base64 -d | sha256sum | cut -d' ' -f1)
                [ -s "$state/seen_$sha" ] || save "seen_$sha" "$now"
                emit "$fp:$flag:$sha:$(read_value "seen_$sha")" "$comment"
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
        sync_host_keys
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
        sync_host_keys
        save usb_link pending
        exit ;;
    profile_aps)
        grep -Fxq -- "$network" "$state/ssids" || exit 2
        [ "$session" = "$(printf '%s' "$3" | /data/adb/ksu/bin/busybox base64 -d)" ] || exit 2
        aps=$(printf '%s' "$2" | /data/adb/ksu/bin/busybox base64 -d)
        if [ -n "$aps" ]; then
            printf '%s\n' "$aps" | grep -Evq '^([[:xdigit:]]{2}:){5}[[:xdigit:]]{2}$' && exit 2
        fi
        save "$(profile_key)_aps" "$aps"
        save previous pending
        exit ;;
    wifi_profile)
        trusted_now || exit 2
        [ "$session" = "$(printf '%s' "$3" | /data/adb/ksu/bin/busybox base64 -d)" ] || exit 2
        key=$(profile_key)
        save tcp_manual_session ""
        case "$2" in default) rm -f "$state/$key";; tls|tcp|both|off) save "$key" "$2";; *) exit 2;; esac
        save previous pending
        exit ;;
    networks)
        cmd wifi list-networks
        printf '\n'
        cmd wifi list-scan-results
        exit ;;
    diagnostics)
        emit events "$(read_value events)"
        emit listener "$(ss -ltnp 2>/dev/null | awk '/"adbd"/ {print $4}')"
        exit ;;
    snapshot|snapshot_ui)
        if [ "$1" = snapshot_ui ]; then
            emit() { printf '%s\000%s\000' "$1" "$2"; }
        fi
        {
        conflict=/data/adb/modules/USB_Auto
        if [ -d "$conflict" ] && [ ! -e "$conflict/disable" ] && [ ! -e "$conflict/remove" ]; then
            emit usb_conflict USB_CONTROLLER_CONFLICT
        fi
        emit context_paused "$(if [ -e "$ram/context_active" ]; then echo 1; else echo 0; fi)"
        emit pause_error "$(read_value pause_error)"
        emit usb_mode "$(usb_mode)"
        emit usb_pause_mode "$(setting usb_pause_mode off)"
        emit wireless_pause_mode "$(setting wireless_pause_mode off)"
        emit usb_context_paused "$(if [ -e "$ram/owned_pause" ]; then echo 1; else echo 0; fi)"
        emit usb_auto_mtp "$(setting usb_auto_mtp 0)"
        emit usb_mtp_unlock "$(setting usb_mtp_unlock 1)"
        emit landscape_exclude "$(read_value landscape_exclude)"
        emit game_list "$(get_game_list)"
        emit mtp_error "$(read_value mtp_error)"
        policy_snapshot
        emit runtime "$(setting runtime_active 1)"
        emit reason "$(setting reason unknown)"
        emit link_state "$link_state"
        emit ports "$(adb_ports)"
        emit tcp_error "$(read_value tcp_error)"
        emit locale "$(setting locale system)"
        globals=$(settings list global 2>/dev/null | awk -F= '$1=="adb_wifi_enabled" || $1=="adb_enabled"')
        emit wifi "$(printf '%s\n' "$globals" | sed -n 's/^adb_wifi_enabled=//p')"
        emit usb "$(printf '%s\n' "$globals" | sed -n 's/^adb_enabled=//p')"

        emit tls "$(getprop service.adb.tls.port)"
        emit tcp "$(getprop service.adb.tcp.port)"
        emit last_tcp_port "$(setting last_tcp_port "$(setting tcp_port 5555)")"
        for channel in tls tcp; do
            if [ -e "$ram/${channel}_closed" ]; then emit "${channel}_paused" 1; fi
        done
        emit tcp_configured "$(read_value tcp_port)"
        emit wifi_profile "$(network_profile)"
        emit profile_aps "$(read_value "$(profile_key)_aps")"
        emit wifi_session "$session"
        emit current "$network"
        emit trusted "$(read_value ssids)"
        emit remaining "$((end > now ? end - now : 0))"
        emit timer_active "$(read_value deadline)"
        radio_issue=$(read_value radio_error)
        usb_issue=$(read_value usb_error)
        emit automation_error "$radio_issue$usb_issue"
        if [ -n "$radio_issue" ]; then emit radio_failed 1; fi
        if [ -n "$usb_issue" ]; then emit usb_failed 1; fi
        for item in automatic boot_start auto_copy; do emit "$item" "$(setting "$item" 1)"; done
        for item in usb_auto_on usb_auto_off; do emit "$item" "$(setting "$item" 0)"; done
        emit ip "$(/system/bin/ip -4 -o addr show wlan0 | awk '{print $4}' | cut -d/ -f1)"
        emit tailscale_ip "$(/system/bin/ip -4 -o addr show tailscale0 2>/dev/null | awk '{print $4}' | cut -d/ -f1)"
        alive=0
        if [ -r "$ram/alive" ]; then
            read -r pid stamp < "$ram/alive"
            uptime=$(cut -d. -f1 /proc/uptime)
            if kill -0 "$pid" 2>/dev/null && [ "$((uptime-stamp))" -lt 30 ] &&
                tr '\0' ' ' < "/proc/$pid/cmdline" | grep -Fq '/smart_wired_wireless_adb/service.sh'; then alive=1; fi
        fi
        emit heartbeat "$((alive * now))"
        emit last_trigger "$(read_value last_trigger)"
        emit model "$(getprop ro.product.model)"
        emit android "$(getprop ro.build.version.release)"
        } | if [ "$1" = snapshot_ui ]; then /data/adb/ksu/bin/busybox base64 -w 0; else cat; fi

        exit ;;
    tick)
        policy_tick "$@" || exit 0
        pause_active=0
        if [ "${2:-all}" != usb ] && { [ "$(setting runtime_active 1)" = 1 ] || [ -e "$ram/context_active" ]; }; then pause_wireless; fi
        if [ "$end" -gt 0 ] && [ "${2:-all}" != usb ]; then
                if [ "$now" -ge "$end" ]; then
                    pause_cancel tls
                    radio 0
                    timer_release
                    pause_link
                    save reason expired
                    save deadline 0
                    log_event '限時結束，已關閉 TLS 無線偵錯'
                else
                    maintain_timer
                    if [ "$pause_active" = 0 ] && [ "$(setting heal 1)" = 1 ]; then
                        recover_wireless_daemon
                        check_listeners 0
                    fi
                fi
        elif [ "$(setting runtime_active 1)" = 1 ] && [ "${2:-all}" != usb ] && [ "$pause_active" = 0 ]; then
            if [ "$automatic" = 1 ] && [ "$link_state" != unknown ] &&
                [ "$session" != "$(read_value paused_session)" ]; then
                desired=0
                if trusted_now; then desired=1; fi
                profile=$(network_profile)
                case "$profile" in tcp|off) desired=0;; esac
                if [ "$net_asleep" = 1 ]; then desired=0; profile=off; fi
                if [ "$net_limit" -gt 0 ] && trusted_now; then
                    if [ "$(read_value limit_session)" != "$session" ] || [ "$(read_value limit_boot)" != "$(cat /proc/sys/kernel/random/boot_id)" ]; then
                        save limit_boot "$(cat /proc/sys/kernel/random/boot_id)"
                        save limit_session "$session"
                        save limit_end "$((elapsed+net_limit*60))"
                    fi
                    if [ "$elapsed" -ge "$(setting limit_end 0)" ]; then desired=0; profile=off; fi
                fi
                if [ -e "$ram/tls_enter" ]; then desired=$(settings get global adb_wifi_enabled); fi
                if [ -e "$ram/tcp_enter" ]; then profile=paused; fi
                if { [ "$profile" = tcp ] || [ "$profile" = both ]; } && [ "$session" != "$(read_value tcp_manual_session)" ]; then
                    profile_port=$net_port
                    [ "$profile_port" != 0 ] || profile_port=$(setting last_tcp_port 5555)
                    if [ -r "$ram/profile_tcp" ]; then
                        read -r prior managed < "$ram/profile_tcp"
                        if [ "$managed" != "$profile_port" ]; then
                            tcp_switch "$profile_port" || exit 1
                            printf '%s %s\n' "$prior" "$profile_port" > "$ram/profile_tcp"
                        fi
                    fi
                    if [ ! -e "$ram/profile_tcp" ] && [ "$(getprop service.adb.tcp.port)" != "$profile_port" ]; then
                        prior=$(getprop service.adb.tcp.port)
                        case "$prior" in ''|-1) prior=0;; esac
                        printf '%s %s\n' "$prior" "$profile_port" > "$ram/profile_tcp"
                        if ! tcp_apply "$profile_port"; then tcp_apply "$prior"; rm -f "$ram/profile_tcp"; exit 1; fi
                    fi
                elif [ "$profile" != paused ] && [ -r "$ram/profile_tcp" ]; then
                    read -r prior managed < "$ram/profile_tcp"
                    if [ "$(getprop service.adb.tcp.port)" = "$managed" ]; then tcp_apply "$prior"; fi
                    rm -f "$ram/profile_tcp"
                fi
                actual=$(settings get global adb_wifi_enabled 2>/dev/null)
                # Android can reset TLS after the connection has already been processed.
                # Reconcile drift without bypassing an explicit pause for this session.
                if [ "$session" != "$(read_value link_session)" ] ||
                    [ "$network" != "$(read_value previous)" ] ||
                    [ "$actual" != "$desired" ]; then
                    if [ ! -e "$ram/tls_enter" ]; then radio "$desired"; fi
                    case "$profile:$desired:$actual" in
                        tcp:*) save reason network_tcp; event='信任 Wi-Fi 規則使用固定 TCP' ;;
                        off:*) save reason network_off; event='信任 Wi-Fi 規則停用 TLS' ;;
                        *:1:0) save reason trusted; event='信任 Wi-Fi 已開啟 TLS 開關' ;;
                        *:1:*) save reason trusted; event='信任 Wi-Fi 的 TLS 開關已開啟' ;;
                        *:0:1) save reason outside; event='已離開信任 Wi-Fi，模組已關閉 TLS' ;;
                        *) save reason outside; event='已離開信任 Wi-Fi，TLS 開關原已關閉' ;;
                    esac
                    remember_link
                    save paused_session ""
                    save last_trigger "$(date '+%m-%d %H:%M:%S') $network"
                    log_event "$event"
                fi
            fi
            if [ "$net_repair" = 1 ] && [ "$(setting heal 1)" = 1 ]; then
                if [ -e "$ram/tls_closed" ] && [ -n "$(getprop service.adb.tcp.port)" ] && [ "$(getprop init.svc.adbd)" != running ]; then sleep 1; fi
                recover_wireless_daemon
                check_listeners "$(setting tcp_port 0)"
            fi
        fi
        if [ "$(setting runtime_active 1)" = 1 ] && [ "${2:-all}" != wifi ]; then usb_rules; fi
        exit ;;
esac
