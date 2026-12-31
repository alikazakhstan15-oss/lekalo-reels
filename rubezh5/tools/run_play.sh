#!/bin/bash
# OUT=папка SET=fp|tp|hud tools/run_play.sh [сцена]
cd "$(dirname "$0")/.."; xvfb-run -a -s '-screen 0 1280x720x24' ${GODOT:-godot} --rendering-driver opengl3 --audio-driver Dummy --fixed-fps 60 --resolution 1280x720 --path . res://tools/${1:-play}.tscn -- --touch --nosave 2>&1 | grep -A3 -E 'ERROR|print' | grep -v -E 'resources still|resource.cpp|^--|vsync|sandbox' | sort | uniq -c | head -20
