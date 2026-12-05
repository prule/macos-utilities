#!/usr/bin/env bash
# Turns on built-in macOS services that are off by default and shows them
# directly in Finder's right-click menu. Other services keep their settings.
# shortcut: the pbs.plist format is undocumented; if an item does not appear,
# tick it once in System Settings and compare with `defaults read pbs NSServicesStatus`.
set -euo pipefail

on='{ enabled_context_menu = 1; enabled_services_menu = 1; presentation_modes = { ContextMenu = 1; ServicesMenu = 1; }; }'

services=(
  "com.apple.Terminal - New Terminal at Folder - newTerminalAtFolder"
  "com.apple.Terminal - New Terminal Tab at Folder - newTerminalTabAtFolder"
)

for svc in "${services[@]}"; do
  defaults write pbs NSServicesStatus -dict-add "\"$svc\"" "$on"
  name=${svc#* - }
  echo "Enabled ${name% - *}"
done

# Make the services system reread its settings
/System/Library/CoreServices/pbs -flush
