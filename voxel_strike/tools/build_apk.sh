#!/bin/sh
# Сборка отладочного APK и проверка подписи. Запуск из корня проекта.
set -e
mkdir -p ../build
godot --headless --import >/dev/null 2>&1 || true
godot --headless --export-debug Android ../build/VOXEL_STRIKE-debug.apk 2>&1 | grep -E "ERROR|error|signed" || true
APKSIGNER=$(command -v apksigner); $APKSIGNER verify --verbose ../build/VOXEL_STRIKE-debug.apk | grep -E "Verifies|v2|v3"
zipalign -c -p 4 ../build/VOXEL_STRIKE-debug.apk && echo "zipalign: ok"
aapt dump badging ../build/VOXEL_STRIKE-debug.apk | grep -E "^package|sdkVersion|targetSdk|native-code|uses-permission"
ls -la ../build/VOXEL_STRIKE-debug.apk
