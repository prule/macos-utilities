#!/usr/bin/env bash
# name: Copy SHA-256
# accepts: file
if (( $# == 1 )); then
  sums=$(shasum -a 256 "$1" | cut -d ' ' -f 1)
  message=$sums
else
  sums=$(cd "$(dirname "$1")" && shasum -a 256 -- "${@##*/}")
  message="Copied $# checksums"
fi
printf '%s' "$sums" | pbcopy
notify "$message"
