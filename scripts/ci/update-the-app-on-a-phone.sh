#!/usr/bin/env bash
# The version of `main` is installed and opened on the phone, then the version of this branch is installed over it and opened. What the phone kept for
# the app has to be there afterwards, and neither version may fall over.
#
#   scripts/ci/update-the-app-on-a-phone.sh <before.apk> <after.apk> <package> <folder for the pictures>
#
# Both are debug builds of one machine, so they carry one signature. An update of an app that came from a store needs the signature of the store.
set -euo pipefail

before="${1:?}" after="${2:?}" package="${3:?}" kept="${4:?}"

installed_first() { adb shell dumpsys package "$package" | grep -m1 firstInstallTime; }
kept_by_the_phone() { adb shell run-as "$package" find . -type f -path '*shared_prefs*' | sort; }
open_it() {
    adb logcat -c
    adb shell monkey -p "$package" -c android.intent.category.LAUNCHER 1 > /dev/null
    sleep 90
    adb exec-out screencap -p > "$kept/$1.png"
    adb shell pidof "$package" > /dev/null || { echo "::error::The $1 version is not running."; adb logcat -d '*:E' | tail -60; exit 1; }
    if adb logcat -d | grep -A12 "FATAL EXCEPTION" | grep "$package"; then echo "::error::The $1 version fell over."; exit 1; fi
}

adb install -r "$before"
open_it before
first="$(installed_first)"
mapfile -t files < <(kept_by_the_phone)
[ "${#files[@]}" -gt 0 ] || { echo '::error::The version before kept nothing, so this shows nothing.'; exit 1; }

adb install -r "$after"
[ "$(installed_first)" = "$first" ] || { echo '::error::The app was installed anew, not updated.'; exit 1; }
open_it after
for file in "${files[@]}"; do
    kept_by_the_phone | grep -Fxq "$file" || { echo "::error::$file is gone after the update."; exit 1; }
done
echo "Updated in place: ${#files[@]} files of the version before are still there, and both versions run."
