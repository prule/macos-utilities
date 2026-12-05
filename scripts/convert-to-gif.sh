#!/usr/bin/env bash
# name: Convert to GIF
# accepts: movie
# 12 fps, at most 800px wide, with a palette made from the video for better colour
for f in "$@"; do
  ffmpeg -nostdin -loglevel error -n -i "$f" \
    -vf "fps=12,scale='min(800,iw)':-1:flags=lanczos,split[a][b];[a]palettegen[p];[b][p]paletteuse" \
    -loop 0 "${f%.*}.gif"
done
notify "Created $# GIF(s)"
