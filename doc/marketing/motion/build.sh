#!/bin/bash
set -eu
cd "$(dirname "$0")"
node score.cjs
ffmpeg -v error -y -f f32le -ar 48000 -ac 2 -i build/score.f32 -af loudnorm=I=-16:TP=-1.5:LRA=9 -ar 48000 build/score.wav
node render.cjs
for cut in app sdk; do
  file="../../../site/assets/promo-$cut"
  magick "build/$cut-poster.png" -resize 1440x -quality 90 "$file-poster.webp"
  ffmpeg -v error -y -i "$file.mp4" -c:v libsvtav1 -preset 8 -crf 33 -c:a libopus -b:a 96k "$file.webm"
done
