#!/system/bin/sh
set -eu
umask 077
# Keep shortcut framework calls outside the ADB state lock.
if [ "${1:-}" = shortcut ]; then
    exec /system/bin/sh "${0%/*}/shortcut.sh" retry
fi
if [ "${1:-}" = packages ]; then
    CLASSPATH="${0%/*}/lib/shortcut.dex" exec app_process /system/bin org.qingcode.smartadb.ShortcutInstaller packages
fi
state=/data/adb/smart_wired_wireless_adb
mkdir -p "$state"
if [ "${1:-}" != "--locked" ]; then
    # Use BusyBox applets in-process where supported. Keep the same state lock.
    export ASH_STANDALONE=1
    bb=/data/adb/ksu/bin/busybox
    exec "$bb" flock -x "$state/lock" "$bb" ash "$0" --locked "$@"
fi
shift
read_value() {
    [ -f "$state/$1" ] || return 0
    case "$1" in
        *_aps|*_seen|ssids|events|game_list|landscape_exclude|app_rules|*error) cat "$state/$1";;
        *) stored=; IFS= read -r stored < "$state/$1" || :; printf '%s' "$stored";;
    esac
}
save() {
    printf '%s\n' "$2" > "$state/$1.new"
    mv "$state/$1.new" "$state/$1"
}
radio() {
    # Binder shell commands must receive pipe/device FDs, including when our caller logs to a private file.
    if ! output=$(settings put global adb_wifi_enabled "$1" 2>&1); then
        printf '%s\n' "$output" >&2
        save radio_error "$output"
        log_event '無線偵錯操作失敗，等待重試'
        return 1
    fi
    if [ "$(settings get global adb_wifi_enabled 2>/dev/null)" != "$1" ]; then
        save radio_error '無線偵錯開關驗證失敗'
        log_event '無線偵錯開關驗證失敗，等待重試'
        return 1
    fi
    save radio_error ''
}
ap() {
    cmd wifi status 2>/dev/null | sed -n 's/.* BSSID: \([0-9a-fA-F:]\{17\}\),.*/\1/p' | head -1 | tr A-F a-f
}
ssid() {
    cmd wifi status 2>/dev/null | sed -n 's/^Wifi is connected to "\(.*\)"$/\1/p' | head -1
}
match_ap() {
    if [ -n "$trusted" ] && [ "$(ap)" = "$trusted" ]; then echo yes; else echo no; fi
}
now=$(date +%s)
end=$(read_value deadline)
trusted=$(read_value trusted)
automatic=$(read_value automatic)
automatic=${automatic:-1}
name=$(read_value trusted_name)
if [ "$1" = boot ] && [ -n "$trusted" ] && [ -z "$name" ] && [ "$(match_ap)" = yes ]; then
    name=$(ssid)
    save trusted_name "$name"
fi
. "${0%/*}/extra.sh"
case "$1" in
    start)
        minutes=${2:-15}
        case "$minutes" in 5|15|30|60|120) ;; *) exit 2 ;; esac
        tcp=$(getprop service.adb.tcp.port)
        live_tcp=$tcp
        before_tls=$(settings get global adb_wifi_enabled)
        if [ -r "$ram/pause_tcp" ]; then read -r tcp < "$ram/pause_tcp"; fi
        if [ "${tcp:-0}" -gt 0 ]; then
            [ "${4:-}" = switch ] || { echo '請先停用固定 TCP 模式，再啟動 TLS 限時計時' >&2; exit 1; }
            [ -w /sys/power/wake_lock ] || exit 1
            if ! tcp_apply 0; then tcp_apply "${live_tcp:-0}"; exit 1; fi
        fi
        target_ready() {
            radio 1 || return 1
            i=0
            while [ "$i" -lt 8 ]; do
                port_open "$(getprop service.adb.tls.port)" && return 0
                i=$((i+1))
                sleep 1
            done
            return 1
        }
        if ! target_ready || ! timer_hold "$((minutes * 60))"; then
            if [ "$before_tls" = 0 ]; then radio 0; fi
            if [ "${live_tcp:-0}" -gt 0 ]; then tcp_apply "$live_tcp"; fi
            echo '無法啟動限時 TLS' >&2
            exit 1
        fi
        pause_cancel tls
        pause_cancel tcp
        rm -f "$ram/profile_tcp"
        save deadline "$(($(date +%s) + minutes * 60))"
        save timer_boot "$(cat /proc/sys/kernel/random/boot_id)"
        uptime=$(cut -d. -f1 /proc/uptime)
        save timer_uptime "$((uptime + minutes * 60))"
        if [ "${tcp:-0}" -gt 0 ]; then save last_tcp_port "$tcp"; save tcp_port 0; fi
        if [ "${3:-temporary}" = permanent ]; then save automatic 0; fi
        arm_timer
        save reason timed
        log_event "已啟動限時 $minutes 分鐘" ;;
    stop)
        pause_cancel tls
        radio 0
        timer_release
        pause_link
        save reason paused
        save deadline 0 ;;
    trust)
        current=$(ap)
        [ -n "$current" ] || { echo '無法辨識目前的 Wi-Fi 存取點' >&2; exit 1; }
        save trusted "$current"
        save trusted_name "$(ssid)"
        save previous pending ;;
    forget)
        if [ -n "$trusted" ] && [ "${end:-0}" -eq 0 ]; then radio 0; fi
        save trusted ''
        save trusted_name ''
        save previous no ;;
    auto_on)
        save automatic 1
        save previous pending
        if [ "${end:-0}" -eq 0 ] && [ "$(match_ap)" = yes ]; then
            radio 1
            save previous yes
        fi ;;
    auto_off)
        save automatic 0 ;;
    tick)
        if [ "${end:-0}" -gt 0 ]; then
            if [ "$now" -ge "$end" ]; then
                radio 0
                save previous "$network"
                save deadline 0
            fi
        elif [ "$automatic" = 1 ] && [ -n "$trusted" ]; then
            current=$(match_ap)
            if [ "$current" != "$(read_value previous)" ]; then
                if [ "$current" = yes ]; then radio 1; else radio 0; fi
                save previous "$current"
            fi
        fi ;;
    status)
        printf '%s\n' "$(settings get global adb_wifi_enabled)" "$(getprop service.adb.tls.port)" "$(getprop service.adb.tcp.port)" "$((end > now ? end - now : 0))" "${name:-${trusted:-—}}" "$automatic" "$(ssid)" ;;
    pairing)
        am start --user 0 -a android.settings.APPLICATION_DEVELOPMENT_SETTINGS ;;
    *) exit 2 ;;
esac
