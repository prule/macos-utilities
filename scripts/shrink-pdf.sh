#!/usr/bin/env bash
# name: Shrink PDF
# accepts: pdf
# Writes <name>-small.pdf with images at 150 dpi, and keeps it only if it is smaller.
for f in "$@"; do
  out="${f%.*}-small.pdf"
  # Ghostscript reads % in the output name as a page number pattern
  gs -q -dNOPAUSE -dBATCH -dSAFER -sDEVICE=pdfwrite -dPDFSETTINGS=/ebook \
    -sOutputFile="${out//%/%%}" "$f"
  before=$(stat -f %z "$f")
  after=$(stat -f %z "$out")
  if (( after >= before )); then
    rm "$out"
    notify "${f##*/} is already as small as it gets"
  else
    notify "${f##*/}: $((before / 1024)) KB → $((after / 1024)) KB"
  fi
done
