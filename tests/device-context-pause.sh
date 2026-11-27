#!/system/bin/sh
# Run detached as root on the target Xiaomi; restores settings on exit.
set -eu
C=/data/adb/modules/smart_wired_wireless_adb/control.sh
S=/data/adb/smart_wired_wireless_adb
R=/dev/smart_adb_runtime
B=/data/local/tmp/smart031-acceptance
mkdir -p "$B"
chmod 700 "$B"
tar -cf "$B/state.tar" -C /data/adb smart_wired_wireless_adb
mkdir -p "$B/before"
tar -xf "$B/state.tar" -C "$B/before"
tls=$(settings get global adb_wifi_enabled 2>&1)
tcp=$(getprop service.adb.tcp.port)
usb=$(settings get global adb_enabled 2>&1)
hadmanual=0; [ ! -e "$R/manual" ] || hadmanual=1
prefs='automatic wireless_pause_mode usb_pause_mode tcp_port deadline timer_boot timer_uptime reason paused_session previous link_session runtime_active game_list usb_mode boot_start usb_link'
save() { printf '%s\n' "$2" > "$S/$1"; }
call() { result=$(sh "$C" "$@" 2>&1) || { echo "CONTROL FAILED $* $result"; return 1; }; }
binder() { result=$("$@" 2>&1) || { echo "BINDER FAILED $* $result"; return 1; }; }
values() { a=$(settings get global adb_wifi_enabled 2>&1); b=$(getprop service.adb.tcp.port); c=$(settings get global adb_enabled 2>&1); printf '%s/%s/%s' "$a" "${b:-0}" "$c"; }
note() { echo "$(date +%s) $* state=$(values)"; }
waitstate() {
 target="$1"; n=0
 while [ "$n" -lt 35 ]; do
  got=$(values)
  if [ "$got" = "$target" ]; then note "MATCH $target"; return 0; fi
  sleep 1; n=$((n+1))
 done
 note "FAIL wanted=$target"; return 1
}
cleanup() {
 status=$?
 trap - EXIT HUP INT TERM
 echo "CLEANUP result=$status"
 save usb_pause_mode off
 save wireless_pause_mode off
 binder wm user-rotation lock 0 || true
 binder wm fixed-to-user-rotation default || true
 binder input keyevent 3 || true
 call tick wifi || true
 for k in $prefs; do
  if [ -f "$B/before/smart_wired_wireless_adb/$k" ]; then cp "$B/before/smart_wired_wireless_adb/$k" "$S/$k"; else rm -f "$S/$k"; fi
 done
 rm -f "$R/context_active" "$R/owned_pause" "$R/pause_tls" "$R/pause_tcp" "$R/tls_closed" "$R/tcp_closed" "$R/original_tls" "$R/pause_timer" "$R/manual"
 [ "$hadmanual" = 0 ] || touch "$R/manual"
 setprop service.adb.tcp.port "$tcp"
 setprop ctl.restart adbd
 binder settings put global adb_wifi_enabled "$tls" || true
 binder settings put global adb_enabled "$usb" || true
 call release_wake || true
 note "RESTORED exit=$status"
 printf '%s\n' "$status" > "$B/result"
 exit "$status"
}
trap cleanup EXIT HUP INT TERM
neutral() { binder am start -n com.android.settings/.Settings; }
game() { binder am start -n com.hg.takashi.ninjagames/com.unity3d.player.UnityPlayerActivity; }
prepare() {
 save usb_pause_mode off
 save wireless_pause_mode off
 neutral
 call tick wifi
 save automatic 0; save runtime_active 1; save usb_mode off; save deadline 0
 call release_wake
 rm -f "$R/manual" "$R/owned_pause"
 binder settings put global adb_enabled 1
 call tcp "$2"
 if [ "$1" = 1 ]; then call enable; else call stop; fi
 waitstate "$1/$2/1"
}
save game_list com.hg.takashi.ninjagames
note BEGIN
# Independent wired / wireless settings.
prepare 1 5555
save usb_pause_mode game
save wireless_pause_mode off
game
waitstate 1/5555/0
neutral
waitstate 1/5555/1
note 'PASS wired-only pause leaves TLS and TCP enabled'
prepare 1 5555
save usb_pause_mode off
save wireless_pause_mode game
game
waitstate 0/0/1
neutral
waitstate 1/5555/1
note 'PASS wireless-only pause leaves USB enabled'
prepare 1 5555
save usb_pause_mode game
save wireless_pause_mode landscape
binder wm fixed-to-user-rotation enabled
binder wm user-rotation lock 1
waitstate 0/0/1
binder wm user-rotation lock 0
waitstate 1/5555/1
binder wm fixed-to-user-rotation default
note 'PASS different wired and wireless modes are independent'
# Both wireless protocols and USB must stop; actual daemon, not a direct test tick.
prepare 1 5555
save usb_pause_mode game
save wireless_pause_mode game
game
waitstate 0/0/0
[ -r "$R/context_active" ] || exit 31
[ "$(cat "$S/tcp_port")" = 5555 ] || exit 32
sleep 8
waitstate 0/0/0
listeners=$(ss -ltnp 2>/dev/null | grep '"adbd"' || true)
echo "PAUSED_LISTENERS=$listeners"
[ -z "$listeners" ] || exit 33
neutral
waitstate 1/5555/1
note 'PASS game all channels and saved TCP'
# TLS only: a running 15-minute timer keeps counting through pause.
prepare 1 0
call start 15
deadline=$(cat "$S/deadline")
before=$(cut -d. -f1 /proc/uptime)
save usb_pause_mode game
save wireless_pause_mode game
game
waitstate 0/0/0
sleep 8
neutral
waitstate 1/0/1
[ "$(cat "$S/deadline")" = "$deadline" ] || exit 34
after=$(cut -d. -f1 /proc/uptime)
echo "TIMER_PAUSE_ELAPSED=$((after-before)) deadline=$deadline"
note 'PASS TLS-only timer resume; TCP stays off'
# TCP only must not enable TLS on exit.
prepare 0 5555
save usb_pause_mode game
save wireless_pause_mode game
game
waitstate 0/0/0
neutral
waitstate 0/5555/1
note 'PASS TCP-only; TLS stays off'
# Neither initially enabled, including trusted-Wi-Fi automation on exit.
prepare 0 0
save usb_pause_mode game
save wireless_pause_mode game
game
waitstate 0/0/0
save automatic 1
neutral
waitstate 0/0/1
sleep 8
waitstate 0/0/1
note 'PASS originally closed stays closed on trusted Wi-Fi'
# Game-only ignores a non-game landscape; landscape mode covers 90 and 270.
prepare 1 5555
save usb_pause_mode game
save wireless_pause_mode game
binder wm fixed-to-user-rotation enabled
binder wm user-rotation lock 1
sleep 10
waitstate 1/5555/1
note 'PASS game-only ignores Settings landscape'
save usb_pause_mode landscape
save wireless_pause_mode landscape
waitstate 0/0/0
binder wm user-rotation lock 3
sleep 8
waitstate 0/0/0
rotation=$(dumpsys window displays 2>&1 | grep mCurrentRotation)
echo "ROTATION_270=$rotation"
binder wm user-rotation lock 0
waitstate 1/5555/1
binder wm fixed-to-user-rotation default
note 'PASS landscape 90 and 270 resume portrait'
# Explicit commands while suspended cancel ownership channel by channel.
prepare 1 5555
save usb_pause_mode game
save wireless_pause_mode game
game
waitstate 0/0/0
call stop
call tcp 0
call usb 0
neutral
waitstate 0/0/0
note 'PASS explicit close overrides restore'
# Accelerated expiry edge uses the real monotonic timer path, no 15-minute claim.
prepare 1 0
call start 15
save usb_pause_mode game
save wireless_pause_mode game
game
waitstate 0/0/0
now=$(date +%s); up=$(cut -d. -f1 /proc/uptime)
save deadline "$((now+8))"; save timer_uptime "$((up+8))"
save automatic 1
sleep 16
[ "$(cat "$S/deadline")" = 0 ] || exit 35
[ "$(cat "$S/reason")" = expired ] || exit 36
neutral
waitstate 0/0/1
sleep 8
waitstate 0/0/1
note 'PASS expiry while paused never reopens TLS'
# Recreating the daemon in the same boot retains RAM ownership.
prepare 1 5555
save usb_pause_mode game
save wireless_pause_mode game
game
waitstate 0/0/0
read oldpid stamp < "$R/alive"
kill "$oldpid"
sleep 8
nohup /data/adb/ksu/bin/busybox setsid sh /data/adb/modules/smart_wired_wireless_adb/service.sh </dev/null >/data/local/tmp/smart031-daemon.log 2>&1 &
sleep 12
waitstate 0/0/0
read newpid stamp < "$R/alive"
[ "$newpid" != "$oldpid" ] || exit 37
kill -0 "$newpid" || exit 38
neutral
waitstate 1/5555/1
echo "DAEMON_RESTART=$oldpid/$newpid"
note 'PASS daemon recreation preserves ownership'
note 'ALL PASS'
