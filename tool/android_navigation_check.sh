#!/usr/bin/env bash
# Navigates in the running emulator while its position moves along
# android_drive.txt, and saves screenshots; see android-check.yml. Runs after
# android_link_check.sh, which installs the app.
set -euo pipefail
app=io.github.johnnyjack123.maps
drive="$(dirname "$0")/android_drive.txt"
trap 'adb logcat -d > screenshots/logcat_navigation.txt' EXIT

shot() { adb exec-out screencap -p > "screenshots/navigation_$1.png"; }
fail() { echo "::error::$1"; shot failed; exit 1; }

# Flutter describes its widgets only while something like uiautomator reads them.
tap() { # text
  local bounds
  for _ in $(seq 10); do
    adb shell uiautomator dump /sdcard/ui.xml > /dev/null 2>&1 || true
    bounds=$(adb exec-out cat /sdcard/ui.xml | grep -oP "(text|content-desc)=\"$1[^>]*bounds=\"\K[^\"]+" | head -1 || true)
    if [ -n "$bounds" ]; then
      # [left,top][right,bottom]
      read -r l t r b <<< "$(tr -c '0-9\n' ' ' <<< "$bounds")"
      adb shell input tap $(((l + r) / 2)) $(((t + b) / 2))
      return
    fi
    sleep 2
  done
  fail "There is no '$1' on the screen."
}

# Moves the device along the lines $1 to $2 of the drive, one per second.
move() {
  sed -n "$1,$2p" "$drive" | while read -r lon lat; do
    adb emu geo fix "$lon" "$lat" 170 9 27 < /dev/null > /dev/null
    sleep 1
  done
}

background() {
  adb shell dumpsys activity services "$app" | grep -c 'isForeground=true' || true
}

for permission in ACCESS_FINE_LOCATION ACCESS_COARSE_LOCATION POST_NOTIFICATIONS; do
  adb shell pm grant "$app" "android.permission.$permission"
done
move 1 1
adb shell "am start -W -a android.intent.action.VIEW -d 'jjmaps://route?by=car&stop=51.05040,13.73730,Altmarkt&stop=51.06250,13.74650,Albertplatz'"
sleep 20
shot route
move 1 1
tap Starten
move 1 12
shot start
[ "$(background)" -ge 1 ] || fail 'Android may stop the navigation in the background.'

adb shell input keyevent KEYCODE_HOME
move 13 30
adb shell cmd statusbar expand-notifications
sleep 2
shot notification
adb shell cmd statusbar collapse
adb shell am start -W -n "$app/.MainActivity"
move 31 46
shot turned

# Off to the north, away from every street of the route.
read -r lon lat <<< "$(sed -n 46p "$drive")"
for i in $(seq 12); do
  adb emu geo fix "$lon" "$(awk "BEGIN { print $lat + $i * 0.00015 }")" 170 9 27 < /dev/null > /dev/null
  sleep 1
done
# The emulator draws the map about twice a second, so the line of the new route
# needs a while to appear.
sleep 15
shot rerouted

tap Beenden
sleep 4
shot ended
[ "$(background)" -eq 0 ] || fail 'The app still follows the position after the navigation.'
adb shell pidof "$app" > /dev/null || fail 'The app is not running anymore.'
if adb logcat -d | grep -E "FATAL EXCEPTION|E/flutter"; then fail 'The app reported an error.'; fi
