#!/bin/bash
# build.sh <project_dir> <out.mp4> — рендер в 3 процесса + звук + финальное кодирование
set -e; E=$(dirname "$(realpath "$0")"); P=$1; O=$2; T=$(mktemp -d); N=$(python3 -c "import json;c=json.load(open('$P/project.json'));print(int(c['dur']*c['fps']))")
pids=(); for i in 0 1 2; do python3 $E/render.py $P $T/$i.mp4 $((N*i/3)) $((N*(i+1)/3)) & pids+=($!); echo "file $T/$i.mp4" >> $T/l; done; for p in ${pids[@]}; do wait $p; done
python3 $E/audio.py $P $T/a.wav
ffmpeg -v error -y -f concat -safe 0 -i $T/l -i $T/a.wav -af loudnorm=I=-14:TP=-1.2:LRA=7 -ar 48000 -c:v libx264 -preset medium -b:v 15M -maxrate 22M -bufsize 30M -profile:v high -pix_fmt yuv420p -colorspace bt709 -color_primaries bt709 -color_trc bt709 -c:a aac -b:a 256k -movflags +faststart -shortest $O; rm -rf $T
