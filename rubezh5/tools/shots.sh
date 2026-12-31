#!/bin/bash
# OUT=папка tools/shots.sh карта…  — снимки карт
cd "$(dirname "$0")/.."
for m in "$@"; do MAP=$m timeout 100 xvfb-run -a -s '-screen 0 1280x720x24' ${GODOT:-godot} --rendering-driver opengl3 --audio-driver Dummy --fixed-fps 60 --resolution 1280x720 --path . res://tools/shots.tscn 2>&1 | grep -E 'SCRIPT|^ERROR' | sort | uniq -c & done; wait
