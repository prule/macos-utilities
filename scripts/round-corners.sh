#!/usr/bin/env bash
# name: Round Corners
# accepts: image
# Saves <name>-rounded.<ext> with transparent corners, radius 4% of the shorter
# side. PNG and WebP keep their format; others become PNG, since JPEG has no transparency.
for f in "$@"; do
  # The newline matters: without it read hits end of input and fails under set -e.
  # -quiet hides warnings such as libpng's "iCCP: extra compressed data".
  read -r w h < <(magick identify -quiet -format '%w %h\n' "${f}[0]")
  r=$(( (w < h ? w : h) / 25 ))
  case "$f" in
    *.png | *.PNG | *.webp | *.WEBP) out="${f%.*}-rounded.${f##*.}" ;;
    *) out="${f%.*}-rounded.png" ;;
  esac
  # Draw an opaque rounded rectangle and keep only the pixels of the image under it
  magick -quiet "${f}[0]" -alpha set \
    \( -size "${w}x${h}" xc:none -draw "roundrectangle 0,0 $((w - 1)),$((h - 1)) $r,$r" \) \
    -compose DstIn -composite "$out"
done
notify "Rounded $# image(s)"
