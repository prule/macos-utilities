# shellcheck shell=bash
# Zips the selection next to it without Finder's .DS_Store and ._ files.
# Set STAMPED=1 before including to add the date and time to the name.
cd "$(dirname "$1")"
if (( $# == 1 )); then base=${1##*/}; else base=Archive; fi
if [[ -n ${STAMPED:-} ]]; then base="$base-$(date +%Y%m%d-%H%M%S)"; fi

out="$base.zip"
n=2
while [[ -e $out ]]; do
  out="$base $n.zip"
  n=$((n + 1))
done

zip -r -X -q "$out" "${@##*/}" -x '*.DS_Store' '._*' '*/._*'
notify "Created $out"
