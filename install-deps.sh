#!/usr/bin/env bash
# Installs the Homebrew packages listed in the Brewfile.
set -euo pipefail
cd "$(dirname "$0")"

if ! command -v brew >/dev/null; then
  echo "Homebrew is not installed. Get it from https://brew.sh and run this again." >&2
  exit 1
fi

brew bundle --file Brewfile
