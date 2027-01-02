#!/usr/bin/env bash
# Ставит приложение в эмулятор, ждёт 60 отрисованных кадров, проверяет касания, поворот фона и отсутствие сбоев.
set -u
pkg=dev.source2lab.prototype
mkdir -p smoke
adb install -r app/build/outputs/apk/debug/app-debug.apk || exit 1
adb logcat -c
count() { adb logcat -d -s source2lab | grep -c "$1"; }
wait_count() {   # $1 - маркер, $2 - сколько раз он должен встретиться, $3 - предел в секундах
  for _ in $(seq "$3"); do [ "$(count "$1")" -ge "$2" ] && return 0; sleep 1; done; return 1
}
rc=0
adb shell am start -W -n $pkg/.MainActivity
wait_count SMOKE_OK 1 90 || { echo "FAIL: кадры не пошли"; rc=1; }
sleep 2
adb exec-out screencap -p > smoke/1-start.png
# Размер экрана в портретной записи; приложение альбомное, поэтому ширина - большая сторона.
read -r a b < <(adb shell wm size | tail -1 | grep -oE '[0-9]+x[0-9]+' | tr 'x' ' ')
W=$(( a > b ? a : b )); H=$(( a > b ? b : a )); echo "экран ${W}x${H}"
cam() { adb logcat -d -s source2lab | grep -o 'CAM .*' | tail -1; }
before=$(cam)
adb shell input swipe $((W/5)) $((H*3/4)) $((W/5)) $((H/2)) 1500           # стик вперёд
sleep 2; walked=$(cam)
adb shell input swipe $((W*3/4)) $((H/2)) $((W*3/5)) $((H/2)) 400          # взгляд влево
sleep 2; turned=$(cam)
echo "до: $before | шаг: $walked | поворот: $turned"
echo "$before $walked $turned" | awk '{ exit !($4 - $10 > 1 && $12 - $18 > 0.1) }' || { echo "FAIL: касания не двигают камеру"; rc=1; }
adb exec-out screencap -p > smoke/2-moved.png
adb logcat -d -s source2lab | grep -q 'PROBE .*запись, затем исполнение' || { echo "FAIL: диагностика не завершилась"; rc=1; }
# Сворачивание и возврат. Android мог и сам пересоздать экран, поэтому считаем относительно текущего момента.
stops=$(count RENDER_STOPPED)
adb shell input keyevent HOME
wait_count RENDER_STOPPED $((stops + 1)) 40 || { echo "FAIL: рендер не остановился при сворачивании"; rc=1; }
oks=$(count SMOKE_OK)
adb shell am start -W -n $pkg/.MainActivity
wait_count SMOKE_OK $((oks + 1)) 60 || { echo "FAIL: рендер не восстановился после сворачивания"; rc=1; }
sleep 2
adb exec-out screencap -p > smoke/3-resumed.png
adb logcat -d > smoke/logcat.txt
adb logcat -d -b crash > smoke/crash.txt
adb logcat -d -s source2lab
if grep -q "$pkg" smoke/crash.txt; then echo "FAIL: сбой"; cat smoke/crash.txt; rc=1; fi
adb shell pidof $pkg || { echo "FAIL: процесс не живёт"; rc=1; }
[ $rc = 0 ] && echo "SMOKE PASSED"
exit $rc
