#!/bin/bash
# cut.sh ДИР_ТРЕЙЛЕРОВ ДИР_ПАКА ДИР_КАДРОВ : нарезка футажей GTA 6 и мемов на кадры
G=$1;K=$2;O=$3
c(){ # имя файл начало длит. ширина высота центрX
 local H=2160 Y=0; [ $2 = T2 ] && H=1608 Y=276; local S=1; if [ $2 = L ];then H=960;Y=60;fi
 local FW=3840; [ $2 = L ] && FW=1920
 mkdir -p $O/$1; local w=$((H*$5/$6)); local x=$(python3 -c "print(int(min(max(0,$FW*$7-$w/2),$FW-$w)))")
 echo "ffmpeg -v error -y -ss $3 -i $G/$2.mp4 -t $4 -vf crop=$w:$H:$x:$Y,scale=$5:$6:flags=lanczos,fps=30 -q:v 2 $O/$1/%03d.jpg"; }
e(){ mkdir -p $O/$1; echo "ffmpeg -v error -y -i $K/$2 -vf fps=30,scale=$3:-2,chromakey=$4:$5:$6,$([ $1 = expl ] && echo null || echo despill=green) -t 3 $O/$1/%03d.png"; }
{ c beach T1 12.7 1.55 1080 1920 .62; c street T1 70.35 2.4 540 1140 .6; c isle T2 6.95 1.1 1080 1920 .5; c neon T1 32.65 1.4 1080 1920 .45
c sea T1 35.75 1.6 1080 1920 .5; c hw T2 34.75 1.7 1080 1920 .55; c lake T2 83.2 1.8 1080 1920 .6; c mask T2 74.85 1.0 1080 1920 .48; c boom T2 118 0.8 1080 1920 .68; c chase T1 45.55 0.93 1080 1920 .5
c sun T1 2.75 2.2 1080 1920 .55; c dusk T2 154.3 1.4 1080 1920 .6; c vice T1 39.9 1.35 1080 1920 .5; c k1 T2 140.6 1.15 540 600 .65; c k2 T1 65.7 0.9 540 600 .62; c k3 L 48.9 1.3 540 600 .45; c k4 T1 27.5 1.4 540 600 .7
e expl ft/018.mp4 900 0x35f010 .13 .06; e shake emo/037.mp4 600 0x00ff00 .24 .08; e clown emo/048.mp4 500 0x00ff00 .24 .08; e star emo/019.mp4 500 0x00ff00 .24 .08; e cry emo/114.mp4 500 0x00ff00 .24 .08; e lol emo/117.mp4 500 0x00ff00 .24 .08; e cool emo/053.mp4 500 0x00ff00 .24 .08; e brow emo/004.mp4 500 0x00ff00 .24 .08
echo "ffmpeg -v error -y -i $K/ft/006.jfif -vf crop=iw*.84:ih*.25,scale=1000:-2 $O/pause.png"
for i in 001 182 109 083 129;do echo "convert $(ls $K/mi/$i.*) -resize 800x800 $O/m$i.jpg";done; } | xargs -P4 -d '\n' -I{} sh -c '{} </dev/null'
