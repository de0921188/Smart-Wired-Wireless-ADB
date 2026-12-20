#!/system/bin/sh
# Runs under control.sh's exclusive lock. Only allow listed, non-secret preferences to travel.
bb=/data/adb/ksu/bin/busybox
mod=${0%/*}
read -r elapsed unused < /proc/uptime
elapsed=${elapsed%%.*}
network_options() {
    net_port=0 net_repair=1 net_sleep=1 net_pause=inherit net_limit=0
    if [ -n "$network" ] && trusted_now; then
        opt="$state/$(profile_key)_options"
        if [ -s "$opt" ]; then read -r net_port net_repair net_sleep net_pause net_limit < "$opt"; fi
    fi
}
screen_off() { dumpsys power 2>/dev/null | grep -Eq 'mWakefulness=(Asleep|Dozing)'; }
channel_context() {
    rule=$2
    if [ "$1" != usb ] && [ "${net_pause:-inherit}" != inherit ]; then rule=$net_pause; fi
    if [ -n "$active_rules" ]; then
        app=$cached_app
        [ -n "$app" ] || return 2
        override=$(awk -v app="$app" -v ch="$1" '$1==app{print (ch=="usb"?$2:ch=="tls"?$3:$4);exit}' "$state/app_rules")
        case "$override" in pause) rm -f "$ram/delay_$1"; return 0;; keep) rule=off;; esac
    fi
    rc=0
    pause_context "$rule" || rc=$?
    if [ "$rc" = 0 ]; then rm -f "$ram/delay_$1"; return 0; fi
    [ "$rc" = 1 ] || return 2
    delay=$(setting resume_delay 0)
    if [ "$delay" -gt 0 ] && { [ -f "$ram/pause_$1" ] || { [ "$1" = usb ] && [ -e "$ram/owned_pause" ]; }; }; then
        until_at=$((elapsed+delay))
        if [ -r "$ram/delay_$1" ]; then read -r until_at < "$ram/delay_$1"; else echo "$until_at" > "$ram/delay_$1"; fi
        [ "$elapsed" -ge "$until_at" ] || return 0
    fi
    rm -f "$ram/delay_$1"
    return 1
}
current_app() {
    dumpsys activity activities 2>/dev/null | awk '/topResumedActivity=|mResumedActivity:/ {for(i=1;i<=NF;i++)if($i ~ /\//){split($i,a,"/");print a[1];exit}}'
}
check_listeners() {
    [ "$link_state" = connected ] && [ "$(getprop init.svc.adbd)" = running ] || return 0
    [ "$(setting heal 1)" = 1 ] && [ "$net_repair" = 1 ] || return 0
    target=$1
    if [ -r "$ram/profile_tcp" ]; then read -r prior target < "$ram/profile_tcp"; fi
    if [ -e "$ram/tcp_enter" ]; then target=0; fi
    retry_at=0 failures=0
    if [ -s "$ram/retry" ]; then read -r retry_at failures < "$ram/retry"; fi
    [ "$elapsed" -ge "$retry_at" ] || return 0
    listeners=$(adb_ports)
    tls_port=$(getprop service.adb.tls.port)
    bad=none
    if [ ! -e "$ram/tls_enter" ] && [ "$(settings get global adb_wifi_enabled)" = 1 ] && [ "$(getprop persist.adb.tls_server.enable)" = 1 ] &&
        { [ -z "$tls_port" ] || ! printf '%s\n' "$listeners" | grep -Fxq "$tls_port"; }; then bad=tls; fi
    if [ "$target" -gt 0 ] && ! printf '%s\n' "$listeners" | grep -Fxq "$target"; then bad=tcp; fi
    if [ "$bad" = none ]; then
        if [ "$failures" -gt 0 ]; then log_event 'ADB 監聽已恢復'; fi
        echo "$((elapsed+30)) 0" > "$ram/retry"
        return 0
    fi
    failures=$((failures+1))
    case "$failures" in 1) wait=5;; 2) wait=15;; 3) wait=60;; *) wait=300;; esac
    echo "$((elapsed+wait)) $failures" > "$ram/retry"
    [ "$failures" -gt 1 ] || return 0
    [ "$failures" -le 4 ] || return 0
    if [ "$bad" = tcp ]; then
        case "$(getprop service.adb.tcp.port)" in ''|0|-1|"$target") tcp_switch "$target" || return 0;; *) return 0;; esac
    elif [ "$failures" = 2 ]; then radio 1
    else setprop ctl.restart adbd || return 0
    fi
    log_event "ADB 監聽修復 $bad"
}
hold_channels() {
    save hold "$1"
    pause_cancel tls
    pause_cancel tcp
    rm -f "$ram/context_active" "$ram/profile_tcp" "$ram/tls_enter" "$ram/tcp_enter"
    if [ "$1" = all ]; then rm -f "$ram/owned_pause" "$ram/ask_usb"; fi
    timer_release
    save deadline 0
    save reason paused
    save previous pending
    log_event '已暫停自動化'
    enforce_hold
}
enforce_hold() {
    result=0
    [ "$(settings get global adb_wifi_enabled)" = 0 ] || radio 0 || result=1
    case "$(getprop service.adb.tcp.port)" in ''|0|-1) ;; *) tcp_apply 0 || result=1;; esac
    [ "$(read_value hold)" != all ] || usb_change 0 || result=1
    return "$result"
}
unhold() {
    save hold ''
    save paused_session ''
    save previous pending
    if [ "$held" = all ]; then save usb_link pending; rm -f "$ram/manual"; fi
    rm -f "$ram/saw_lock" "$ram/retry"
    log_event '已解除暫停'
    if [ "$(setting runtime_active 1)" = 1 ] && [ "$(setting tcp_port 0)" -gt 0 ]; then tcp_switch "$(read_value tcp_port)"; fi
}
policy_tick() {
    if [ -z "$held" ] && [ "$end" = 0 ] && [ "$(setting runtime_active 1)" = 0 ] && [ ! -e "$ram/context_active" ]; then return 1; fi
    active_rules=$(read_value app_rules)
    cached_app=''
    if [ -n "$active_rules" ] || [ "$(setting usb_pause_mode off)" != off ] || [ "$(setting wireless_pause_mode off)" != off ]; then cached_app=$(current_app); fi
    if [ "${2:-}" = usb ] && [ "$held" != all ]; then return 0; fi
    if [ -n "$held" ] && [ "$held" != all ] && [ "${2:-}" = all ] && [ "$(setting runtime_active 1)" = 1 ]; then usb_rules; fi
    case "$held" in
        all|boot|forever) enforce_hold; return 1;;
        unlock)
            if ! unlocked; then touch "$ram/saw_lock"; elif [ -e "$ram/saw_lock" ]; then unhold; return 1; fi
            enforce_hold; return 1;;
        timed) if [ "$elapsed" -lt "$(setting hold_end 0)" ]; then enforce_hold; return 1; fi; unhold;;
    esac
    network_options
    if [ -n "$bssid" ] && [ -n "$network" ] && grep -Fxq -- "$network" "$state/ssids" 2>/dev/null; then
        seen="$(profile_key)_seen"
        if ! grep -Fxiq "$bssid" "$state/$seen" 2>/dev/null; then
            save "$seen" "$( { read_value "$seen"; echo "$bssid"; } | tail -16)"
        fi
    fi
    if [ "$net_pause" != inherit ] && [ -z "$cached_app" ]; then cached_app=$(current_app); fi
    if [ "${2:-}" != usb ] && [ "$net_sleep" = 0 ] && screen_off; then net_asleep=1; else net_asleep=0; fi
    return 0
}
portable() {
    for pref in locale auto_copy resume_delay lock_mtp usb_mtp_unlock usb_pause_mode wireless_pause_mode game_list landscape_exclude app_rules heal; do
        [ ! -f "$state/$pref" ] || emit "$pref" "$(read_value "$pref")"
    done
}
validate_pref() {
    case "$1:$2" in
        locale:system|locale:zh-Hant|locale:zh-CN|locale:en|resume_delay:0|resume_delay:3|resume_delay:5|resume_delay:10) return 0;;
        auto_copy:[01]|lock_mtp:[01]|usb_mtp_unlock:[01]|heal:[01]|usb_pause_mode:game|usb_pause_mode:off|usb_pause_mode:landscape|wireless_pause_mode:game|wireless_pause_mode:off|wireless_pause_mode:landscape) return 0;;
        app_rules:*|game_list:*|landscape_exclude:*)
            [ "${#2}" -le 8192 ] && printf '%s\n' "$2" | awk -v k="$1" 'NF {if($1 !~ /^[A-Za-z][A-Za-z0-9_]*(\.[A-Za-z0-9_]+)+$/ || seen[$1]++)exit 1; if(k=="app_rules"){if(NF!=4)exit 1;for(i=2;i<=4;i++)if($i !~ /^(pause|keep|inherit)$/)exit 1}else if(NF!=1)exit 1}' ;;
        *) return 1;;
    esac
}
policy_snapshot() {
    network_options
    emit options "$net_port $net_repair $net_sleep $net_pause $net_limit"
    emit seen_aps "$(read_value "$(profile_key)_seen")"
    emit bssid "$bssid"
    emit hold "$held"
    emit heal "$(setting heal 1)"
    emit lock_mtp "$(setting lock_mtp 0)"
    emit resume_delay "$(setting resume_delay 0)"
    emit app_rules "$(read_value app_rules)"
    emit daemon "$(getprop init.svc.adbd)"
    emit mdns "$(getprop init.svc.mdnsd)"
    emit power "$(dumpsys battery 2>/dev/null | awk '/powered: true/{print $1;exit}')"
    emit repair "$(cat "$ram/retry" 2>/dev/null || true)"
    emit timer_engine "$(cat "$ram/engine" 2>/dev/null || true)"
    emit usb_kind "$(usb_kind)"
    emit ask_usb "$(if [ -e "$ram/ask_usb" ]; then echo 1; fi)"
    emit mtp "$(getprop sys.usb.state)"
    emit trusted_key "$(if trusted_key; then echo 1; else echo 0; fi)"
    emit latest "$(tail -1 "$state/events" 2>/dev/null || true)"
    emit wifi_age "$(wifi_age)"
    emit sockets "$(ss -tnp 2>/dev/null | awk '/ESTAB/ && /"adbd"/{n++}END{print n+0}')"
}
wifi_age() {
    ts=0
    if [ -r "$ram/wifi" ]; then read -r ts < "$ram/wifi"; fi
    if [ "$ts" -gt 0 ]; then echo "$((elapsed-ts))"; else echo 999; fi
}
usb_kind() {
    set -- $(usb_link_status)
    case "${1:-unknown}:${2:-false}" in
        false:*) echo detached;;
        true:true) echo data;;
        true:*) if usb_udc_enumerated; then echo data
            elif dumpsys usb | grep -Eq 'current_data_role=host|currentDataRole=host'; then echo OTG
            else echo power; fi;;
        *) echo unknown;;
    esac
}
arm_timer() {
    target=$(read_value timer_uptime)
    if [ -x "$mod/lib/wake" ] && pid=$("$mod/lib/wake" "$target" 2>/dev/null) && [ -n "$pid" ] && kill -0 "$pid" 2>/dev/null; then
        printf '%s %s\n' "$pid" "$target" > "$ram/alarm"
        echo alarm > "$ram/engine"
        timer_release
    else
        echo wakelock > "$ram/engine"
        rm -f "$ram/alarm"
    fi
}
maintain_timer() {
    if [ -s "$ram/alarm" ]; then
        read -r pid target < "$ram/alarm"
        if [ "$target" = "$(read_value timer_uptime)" ] && [ "$(readlink /proc/"$pid"/exe)" = "$mod/lib/wake" ]; then return 0; fi
    fi
    timer_hold "$((end-now))"
    echo wakelock > "$ram/engine"
}
held=$(read_value hold)
case "$1" in
    tile_enable)
        [ -z "$held" ] && trusted_now && [ ! -e "$ram/context_active" ] && [ "$end" -eq 0 ] || exit 1
        case "$(network_profile)" in off|tcp) exit 1;; esac
        radio 1; save reason manual; save paused_session ''; exit;;
    hold)
        case "$2" in
            15|60) save hold_end "$((elapsed+$2*60))"; hold_channels timed;;
            boot|all|forever|unlock) hold_channels "$2";;
            resume) unhold;;
            *) exit 2;;
        esac
        exit;;
    export_options) portable; exit;;
    import_options)
        printf '%s' "$2" | "$bb" base64 -d > "$ram/import"
        [ "$(wc -c < "$ram/import")" -le 49152 ] || exit 2
        for pass in validate apply; do
            while IFS="$(printf '\t')" read -r k v; do
                value=$(printf '%s' "$v" | "$bb" base64 -d)
                validate_pref "$k" "$value" || exit 2
                if [ "$pass" = apply ]; then save "$k" "$value"; fi
            done < "$ram/import"
        done
        rm -f "$ram/import"; exit;;
    preference)
        value=$(printf '%s' "$3" | "$bb" base64 -d)
        validate_pref "$2" "$value" || exit 2
        save "$2" "$value"; exit;;
    options)
        [ "$session" = "$(printf '%s' "$3" | "$bb" base64 -d)" ] && trusted_now || exit 2
        printf '%s\n' "$2" | grep -Eq '^[0-9]{1,5} [01] [01] (inherit|off|game|landscape) (0|5|15|30|60|120)$' || exit 2
        port=${2%% *}
        [ "$port" = 0 ] || { [ "$port" -ge 1024 ] && [ "$port" -le 65535 ]; } || exit 2
        save limit_session ""
        save "$(profile_key)_options" "$2"; save previous pending; exit;;
    approve_usb)
        [ "$held" != all ] || exit 1
        [ -f "$ram/ask_usb" ] && [ "$(usb_mode)" = confirm ] && [ "$(usb_kind)" = data ] && unlocked || exit 1
        usb_change 1; rm -f "$ram/ask_usb"; exit;;
    repair) rm -f "$ram/retry" "$ram/adbd_retry"; echo '0 1' > "$ram/retry"; set -- tick wifi;;
    boot)
        if [ "$(read_value initialized_boot)" != "$(cat /proc/sys/kernel/random/boot_id)" ]; then
            case "$held" in boot|timed|unlock) held=''; save hold '';; esac
        fi;;
esac
if [ -n "$held" ]; then
    case "$1" in config) case "$2:$3" in automatic:1|boot_start:1) exit 1;; esac;; boot) save runtime_active "$(setting boot_start 1)"; save initialized_boot "$(cat /proc/sys/kernel/random/boot_id)"; exit;;
        enable|start|tcp|resume_monitor) echo '請先解除暫停' >&2; exit 1;;
        usb) if [ "$held" = all ]; then exit 1; fi;;
    esac
fi
