#!/bin/bash
# build.sh <папка подкадров>: сборка готового MP4
set -e; D=$(cd "$(dirname "$0")/.." && pwd)
L=$(ffmpeg -hide_banner -i $D/mix_raw.wav -af loudnorm=I=-15:TP=-1.5:LRA=11:print_format=json -f null - 2>&1 | sed -n '/^{/,/^}/p')
v(){ echo "$L" | grep "\"$1\"" | sed 's/.*: "\(.*\)".*/\1/'; }
ffmpeg -v error -y -framerate 120 -i $1/%05d.jpg -i $D/mix_raw.wav -filter_complex "[0:v]tmix=frames=4,select='eq(mod(n,4),3)',setpts=N/30/TB,format=yuv420p[v];[1:a]loudnorm=I=-15:TP=-1.5:LRA=11:measured_I=$(v input_i):measured_TP=$(v input_tp):measured_LRA=$(v input_lra):measured_thresh=$(v input_thresh):offset=$(v target_offset),aresample=48000,alimiter=limit=0.8:level=0[a]" -map '[v]' -map '[a]' -r 30 -c:v libx264 -crf 18 -preset medium -profile:v high -c:a aac -b:a 192k -movflags +faststart $D/VOXEL_STRIKE_02_v3.mp4
