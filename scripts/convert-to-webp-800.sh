#!/usr/bin/env bash
# name: Convert to WebP (800px wide)
# accepts: image
out_name() { printf '%s\n' "${1%.*}-800w.webp"; }
cwebp_opts() {
  local width
  width=$(sips -g pixelWidth "$1" | awk '/pixelWidth/ {print $2}')
  # Only shrink: cwebp would scale a smaller image up
  echo "-resize $((width > 800 ? 800 : width)) 0"
}
# include: lib/webp.sh
