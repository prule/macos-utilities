#!/usr/bin/env bash
# name: Convert to WebP (800px wide)
# accepts: image
for f in "$@"; do
  width=$(sips -g pixelWidth "$f" | awk '/pixelWidth/ {print $2}')
  # Only shrink: cwebp would scale a smaller image up
  cwebp -quiet -q 80 -resize $((width > 800 ? 800 : width)) 0 "$f" -o "${f%.*}-800w.webp"
done
notify "Converted $# image(s)"
