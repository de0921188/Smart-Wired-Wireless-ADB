#!/system/bin/sh
# Run detached as root on the target Xiaomi; restores settings on exit.
set -eu
C=/data/adb/modules/smart_wired_wireless_adb/control.sh
S=/data/adb/smart_wired_wireless_adb
R=/dev/smart_adb_runtime
B=/data/local/tmp/smart031-youtube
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
 binder input keyevent 127 || true
 binder cmd media_session dispatch pause || true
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
playback() { dumpsys media_session 2>/dev/null | awk '/YouTube playerlib com.google.android.youtube/ {youtube=1} youtube && /state=PlaybackState/ {print;exit}'; }
playing() {
 p=$(playback); echo "YOUTUBE_PLAYBACK=$p"
 case "$p" in *'state=PLAYING(3)'*) return 0;; esac
 binder cmd media_session dispatch play
 sleep 4
 p=$(playback); echo "YOUTUBE_PLAYBACK_RETRY=$p"
 case "$p" in *'state=PLAYING(3)'*) return 0;; *) return 1;; esac
}
rotation() { dumpsys window displays 2>/dev/null | awk '/mCurrentRotation=/ {sub(/.*mCurrentRotation=/,"");print $1;exit}'; }
note BEGIN_YOUTUBE
prepare 1 5555
save usb_pause_mode game
save wireless_pause_mode game
binder am start -a android.intent.action.VIEW -d 'https://www.youtube.com/watch?v=aqz-KE-bpKQ' -p com.google.android.youtube
sleep 15
playing
front=$(dumpsys activity activities 2>/dev/null | grep topResumedActivity)
echo "YOUTUBE_FOREGROUND=$front"
case "$front" in *com.google.android.youtube/*) ;; *) exit 41;; esac
binder wm fixed-to-user-rotation enabled
binder wm user-rotation lock 1
sleep 10
playing
[ "$(rotation)" = ROTATION_90 ] || exit 42
waitstate 1/5555/1
note 'PASS YouTube playing landscape game-only stays enabled'
save usb_pause_mode landscape
save wireless_pause_mode landscape
waitstate 0/0/0
playing
sleep 8
waitstate 0/0/0
playing
note 'PASS YouTube playing landscape all channels paused'
binder wm user-rotation lock 0
waitstate 1/5555/1
playing
[ "$(rotation)" = ROTATION_0 ] || exit 43
note 'PASS YouTube playing portrait all channels restored'
note ALL_YOUTUBE_PASS
