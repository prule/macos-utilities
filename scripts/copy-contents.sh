#!/usr/bin/env bash
# name: Copy Contents
# accepts: file
for f in "$@"; do
  if [[ -s $f && $(file -b --mime-encoding "$f") == binary ]]; then
    notify "Not a text file: ${f##*/}"
    exit 1
  fi
done
cat "$@" | pbcopy
notify "Copied $(pbpaste | wc -l | tr -d ' ') lines"
