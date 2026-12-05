#!/usr/bin/env bash
# Copies every Quick Action into ~/Library/Services, replacing older copies.
set -euo pipefail
cd "$(dirname "$0")"

dest="$HOME/Library/Services"
mkdir -p "$dest"

for wf in quick-actions/*.workflow; do
  name=$(basename "$wf")
  rm -rf "${dest:?}/$name"
  cp -R "$wf" "$dest/"
  echo "Installed $name"
done

./enable-builtin-services.sh
