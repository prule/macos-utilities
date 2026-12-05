#!/usr/bin/env bash
# name: Convert to WebP
# accepts: image
for f in "$@"; do
  cwebp -quiet -q 80 "$f" -o "${f%.*}.webp"
done
notify "Converted $# image(s)"
