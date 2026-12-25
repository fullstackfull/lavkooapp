#!/usr/bin/env bash
# Walks through the original app on an emulator with the look worn, and keeps what the phone showed.
#
#   PHONE=<the serial of an emulator> scripts/ci/look-at-the-app-on-a-phone.sh <a checkout of lavkoo> <folder for what is kept>
#
# The checkout of the server serves a world of its own tests on 127.0.0.1, which the phone reaches through `adb reverse`. The walk
# (`integration_test/the_look_on_a_phone.dart`) says in the phone's log when a page is ready to be looked at, when the phone has to stand still
# and what it measured; this script takes the picture, turns the phone's own animations off or on, and writes the figures down. The whole walk
# is recorded beside it, in pieces of three minutes, which is the longest one a phone records.
set -euo pipefail

phone="${PHONE:?the serial of an emulator}"
server="$(cd "${1:?a checkout of lavkoo}" && pwd)"
mkdir -p "${2:?the folder for what is kept}"
kept="$(cd "$2" && pwd)"
cd "$(dirname "${BASH_SOURCE[0]}")/../.."

port=8821
work="$(mktemp -d)"
started=()
stop() {
    trap - EXIT
    touch "$work/over"
    timeout 20 adb -s "$phone" shell pkill -INT screenrecord 2>/dev/null || true
    sleep 3
    for one in "${started[@]}"; do
        kill "$one" 2>/dev/null || true
    done
    timeout 120 adb -s "$phone" pull /sdcard/look "$work/recorded" > /dev/null 2>&1 || true
    find "$work/recorded" -name '*.mp4' -size +1k -exec mv {} "$kept/" \; 2>/dev/null || true
    grep --no-filename --text ' testing.ERROR' "$work/world"/storage/logs/*.log 2>/dev/null | cut -c1-400 > "$kept/server-errors.txt" || true
    rm -rf -- "${work:?}"
}
trap stop EXIT

SERVED_WORLD_LOOK=signature_glass SERVED_WORLD_PROVIDER_PORT=$((port + 1)) \
    bash "$server/scripts/ci/serve-a-world.sh" "$work/world" "$port" tests/Feature/Storefront/TheCustomerAppsWorldIsServedTest.php > "$kept/server.txt" 2>&1 &
started+=($!)
for _ in $(seq 1 240); do
    curl --noproxy '*' --silent --output /dev/null "http://127.0.0.1:$port/" && break
    kill -0 "${started[0]}" 2>/dev/null || { cat "$kept/server.txt"; exit 1; }
    sleep 0.5
done
adb -s "$phone" reverse "tcp:$port" "tcp:$port"
adb -s "$phone" reverse "tcp:$((port + 1))" "tcp:$((port + 1))"

adb -s "$phone" shell 'rm -rf /sdcard/look; mkdir -p /sdcard/look'
(
    part=1
    while [ ! -e "$work/over" ]; do
        adb -s "$phone" shell screenrecord --size 540x1170 --bit-rate 3000000 --time-limit 180 "/sdcard/look/walk-$(printf '%02d' "$part").mp4" || sleep 2
        part=$((part + 1))
    done
) > /dev/null 2>&1 < /dev/null &
started+=($!)

listen() {
    local mark number asked what
    while IFS='|' read -r mark number asked what _; do
        [ "${mark##* }" = LOOK ] || continue
        case "$asked" in
            picture)
                adb -s "$phone" exec-out screencap -p > "$kept/$what.png" < /dev/null
                echo "picture $what"
                ;;
            movement)
                [ "$what" = 0 ] || [ "$what" = 1 ] || continue
                adb -s "$phone" shell settings put global transition_animation_scale "$what" < /dev/null
                adb -s "$phone" shell settings put global animator_duration_scale "$what" < /dev/null
                echo "the phone's animations: $what"
                ;;
            measured) echo "$what" | tee -a "$kept/measured.txt" ;;
        esac
        : "$number"
    done
}
adb -s "$phone" logcat -c
adb -s "$phone" logcat -v raw -s flutter:I < /dev/null | listen &
started+=($!)

status=0
SERVED_WORLD_ADDRESS="http://127.0.0.1:$port" timeout "${LONGEST_RUN:-2400}" flutter test --device-id "$phone" --reporter expanded \
    --dart-define=GCC_STOREFRONTS_ENABLED=true "--dart-define=SHOP_ADDRESS=http://127.0.0.1:$port" \
    integration_test/the_look_on_a_phone.dart 2>&1 | tee "$kept/walk.txt" || status=$?
grep --quiet 'All tests passed!' "$kept/walk.txt" || status=1
if [ "$status" -ne 0 ]; then
    echo "::error::The walk through the look stopped."
    timeout 60 adb -s "$phone" exec-out screencap -p > "$kept/where-it-stopped.png" || true
    timeout 60 adb -s "$phone" logcat -d -v brief '*:E' flutter:V | tail -400 > "$kept/phone-log.txt" || true
fi
exit "$status"
