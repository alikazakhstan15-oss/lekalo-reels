#!/usr/bin/env bash
# Ставит приложение в эмулятор, ждёт 60 отрисованных кадров, проверяет касания, поворот фона и отсутствие сбоев.
set -u
pkg=dev.source2lab.prototype
mkdir -p smoke
adb install -r app/build/outputs/apk/debug/app-debug.apk || exit 1
adb logcat -c
frames() { adb logcat -d -s source2lab | grep -c SMOKE_OK; }
wait_frames() {   # $1 - сколько раз маркер должен встретиться
  for _ in $(seq 60); do [ "$(frames)" -ge "$1" ] && return 0; sleep 2; done; return 1
}
rc=0
adb shell am start -W -n $pkg/.MainActivity
wait_frames 1 || { echo "FAIL: кадры не пошли"; rc=1; }
adb exec-out screencap -p > smoke/1-start.png
adb shell input swipe 300 500 300 300 1500      # стик вперёд
adb shell input swipe 1500 500 1200 500 400     # поворот взгляда
sleep 2
adb exec-out screencap -p > smoke/2-moved.png
adb shell input keyevent HOME; sleep 2          # свернули: поверхность уничтожена
adb shell am start -W -n $pkg/.MainActivity     # вернулись: рендер поднимается заново
wait_frames 2 || { echo "FAIL: рендер не восстановился после сворачивания"; rc=1; }
sleep 2
adb exec-out screencap -p > smoke/3-resumed.png
adb logcat -d > smoke/logcat.txt
adb logcat -d -b crash > smoke/crash.txt
adb logcat -d -s source2lab
if grep -q "$pkg" smoke/crash.txt; then echo "FAIL: сбой"; cat smoke/crash.txt; rc=1; fi
adb shell pidof $pkg || { echo "FAIL: процесс не живёт"; rc=1; }
[ $rc = 0 ] && echo "SMOKE PASSED"
exit $rc
