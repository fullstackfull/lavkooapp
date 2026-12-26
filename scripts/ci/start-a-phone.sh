#!/usr/bin/env bash
# Starts the emulator `phone` without a window and waits until it answers.
#
#   scripts/ci/start-a-phone.sh <mesa|swangle> <file for what the emulator says>
#
# A machine of GitHub has no graphics card. `mesa` hands the phone the complete OpenGL that Mesa draws with the processor; `swangle` is the
# emulator's own imitation. Either way it is a software picture: right for how a page looks, worthless for how fast a real phone draws it.
set -euo pipefail

log="${2:?a file for what the emulator says}"
find "${ANDROID_AVD_HOME:?the folder of the phones}" -name '*.lock' -exec rm -rf {} + 2>/dev/null || true
# The phone has no name server, so nothing it shows can come from outside this machine.
phone=(emulator -avd phone -no-window -no-audio -no-boot-anim -no-snapshot -memory 4096 -dns-server 192.0.2.1)
case "${1:?mesa or swangle}" in
    mesa) LIBGL_ALWAYS_SOFTWARE=1 nohup xvfb-run --auto-servernum "${phone[@]}" -gpu host -feature -Vulkan > "$log" 2>&1 & ;;
    swangle) nohup "${phone[@]}" -gpu swangle_indirect -feature -Vulkan > "$log" 2>&1 & ;;
    *) echo "mesa or swangle" >&2; exit 2 ;;
esac
timeout 600 adb wait-for-device shell 'while [ "$(getprop sys.boot_completed)" != 1 ]; do sleep 2; done' || { tail -40 "$log"; exit 1; }
adb shell settings put global window_animation_scale 0
adb shell input keyevent 82
grep -iE 'renderer|graphics|gpu' "$log" | head -8 || true
