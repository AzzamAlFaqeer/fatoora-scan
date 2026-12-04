#!/usr/bin/env bash
# Puts synthetic receipt images in the gallery, waits until MediaStore lists them, then records.
set -uo pipefail
adb shell mkdir -p /sdcard/Pictures
for f in cafe-ar.png grocery-ar.png; do
  adb push tool/demo/receipts/$f /sdcard/Pictures/$f
  for i in $(seq 1 30); do
    adb shell am broadcast -a android.intent.action.MEDIA_SCANNER_SCAN_FILE -d file:///sdcard/Pictures/$f > /dev/null || true
    out=$(adb shell content query --uri content://media/external/file --projection _id:_display_name --where "_display_name='$f'" 2>&1)
    echo "scan check $f $i: $out"
    if echo "$out" | grep -q "$f"; then break; fi
    sleep 2
  done
done
bash tool/demo/record_and_drive.sh build/app/outputs/flutter-apk/app-debug.apk sa.fatoora.fatoora_scan tool/demo/steps_real.json demo-out
