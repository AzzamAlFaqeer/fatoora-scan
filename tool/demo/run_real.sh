#!/usr/bin/env bash
# Puts synthetic receipt images where the Android picker can see them, then records.
set -uo pipefail
adb shell mkdir -p /sdcard/Pictures /sdcard/Download
for f in cafe-ar.png grocery-ar.png; do
  adb push samples/$f /sdcard/Pictures/$f
  adb push samples/$f /sdcard/Download/$f
  adb shell am broadcast -a android.intent.action.MEDIA_SCANNER_SCAN_FILE -d file:///sdcard/Pictures/$f || true
done
bash tool/demo/record_and_drive.sh build/app/outputs/flutter-apk/app-debug.apk sa.fatoora.fatoora_scan tool/demo/steps_real.json demo-out
