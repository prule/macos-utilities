#!/usr/bin/env bash
# name: Remove Quarantine
# accepts: any
# xattr exits non-zero when an item has no quarantine flag, which is fine here
xattr -dr com.apple.quarantine "$@" 2>/dev/null || true
notify "Cleared $# item(s)"
