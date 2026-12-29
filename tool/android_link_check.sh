#!/usr/bin/env bash
# Installs the release APK on the running emulator, opens links with it and
# saves a screenshot after each; see .github/workflows/android-check.yml.
set -euo pipefail
app=io.github.johnnyjack123.maps
mkdir -p screenshots
trap 'adb logcat -d > screenshots/logcat.txt' EXIT

open_link() { # name, link
  adb shell "am start -W -a android.intent.action.VIEW -d '$2'"
  sleep 25
  adb exec-out screencap -p > "screenshots/$1.png"
  adb shell pidof "$app" || { echo "::error::The app is not running after the link '$1'."; exit 1; }
}

# The emulator counts as started before its network works.
for _ in $(seq 60); do
  adb shell dumpsys connectivity | grep -q 'NetworkAgentInfo.*VALIDATED' && break
  sleep 2
done

place='jjmaps://place?at=51.05196,13.74162,Frauenkirche&kind=place_of_worship'
adb install build/app/outputs/flutter-apk/app-release.apk
open_link place "$place"
first=$(adb shell pidof "$app")
open_link route 'jjmaps://route?by=car&stop=51.05040,13.73730,Altmarkt&stop=51.16625,13.47144,Dom%20zu%20Mei%C3%9Fen'
[ "$(adb shell pidof "$app")" = "$first" ] || { echo '::error::The app restarted between the links.'; exit 1; }

adb shell am force-stop "$app"
open_link place_again "$place"
