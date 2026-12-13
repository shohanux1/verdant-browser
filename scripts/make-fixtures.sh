#!/bin/bash
# Generates the binary benchmark fixtures (deterministic inputs, so every run is identical).
# Requires ffmpeg: brew install ffmpeg
set -euo pipefail
cd "$(dirname "$0")/../BenchmarkFixtures"
mkdir -p images media
if [ ! -f images/photo-50.jpg ]; then
  for i in $(seq 1 50); do
    color=$(printf '%02x%02x%02x' $((i*5%256)) $((i*37%256)) $((i*91%256)))
    ffmpeg -loglevel error -y -f lavfi -i "color=c=0x${color}:s=800x600,noise=alls=40:allf=t:all_seed=${i}" \
      -frames:v 1 -q:v 4 "images/photo-${i}.jpg"
  done
fi
if [ ! -f media/clip.mp4 ]; then
  ffmpeg -loglevel error -y -f lavfi -i "testsrc2=s=640x360:r=30" -f lavfi -i "sine=frequency=440" -t 6 \
    -c:v libx264 -pix_fmt yuv420p -profile:v baseline -c:a aac -movflags +faststart -shortest media/clip.mp4
fi
echo "Fixtures ready in $(pwd)"
