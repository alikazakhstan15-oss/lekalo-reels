#!/bin/bash
# Прогон всех режимов ботами (4 параллельно). GODOT=/путь/к/godot tools/autotest.sh
cd "$(dirname "$0")/.."; G=${GODOT:-godot}
printf '%s\n' ${@:-bomb:bazar:1:4 bomb:port:1:4 tdm:hangar:1:0 tdm:bazar:2:0 ffa:port:1:0 race:hangar:2:0 waves:bazar:1:0} | xargs -P4 -I{} bash -c 'IFS=: read m k d r <<< "{}"; o=$(MODE=$m MAP=$k DIFF=$d ROUNDS=$r SEED=${SEED:-7} timeout ${T:-85} '$G' --headless --fixed-fps 60 --path . res://tools/auto.tscn -- --nosave 2>&1 | head -c 60000); c=$?; echo "[$c] $(echo "$o" | grep -E "^(bomb|tdm|ffa|race|waves|r[0-9])|ОШИБКА")"; echo "$o" | grep -A2 -E "SCRIPT ERROR|^ERROR" | sort | uniq -c | sort -rn | head -8'
