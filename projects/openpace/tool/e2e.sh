#!/usr/bin/env bash
# The whole app on an Android emulator, with the phone moving like a runner. Called by CI.
set -u
mkdir -p build/e2e
adb shell settings put secure location_mode 3
# About 4 m each second to the north-east, and a photo of the screen every 4 seconds.
( n=0; while true; do
    adb emu geo fix "$(awk "BEGIN{print 77.6 + $n * 0.000026}")" "$(awk "BEGIN{print 12.9 + $n * 0.000026}")" 900 >/dev/null 2>&1
    [ $((n % 4)) = 0 ] && adb exec-out screencap -p > "build/e2e/$(printf %04d "$n").png" 2>/dev/null
    n=$((n + 1)); sleep 1
  done ) &
move=$!
flutter build apk --debug --target integration_test/app_test.dart --target-platform android-x64 &&
  adb install -r -g build/app/outputs/flutter-apk/app-debug.apk &&
  flutter test integration_test/app_test.dart -d emulator-5554
code=$?
kill "$move"
[ "$code" = 0 ] || adb logcat -d -t 400 > build/e2e/logcat.txt
exit "$code"
