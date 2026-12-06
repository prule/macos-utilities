#!/usr/bin/env bash
# Undoes install.sh: removes the Quick Actions from ~/Library/Services and the
# settings that switched them and the built-in Terminal services on. Other
# services are left alone.
#   ./uninstall.sh              remove the Quick Actions and their settings
#   ./uninstall.sh --brew       also uninstall the Brewfile's Homebrew packages,
#                               if nothing else installed with Homebrew needs them
#   ./uninstall.sh --finder     also put back the settings finder-defaults.sh changed
#   ./uninstall.sh --dry-run    show what would be done, change nothing
# Options can be combined.
set -euo pipefail
cd "$(dirname "$0")"

brew=false finder=false dry=false
for arg in "$@"; do
  case $arg in
    --brew) brew=true ;;
    --finder) finder=true ;;
    --dry-run) dry=true ;;
    *) echo "Unknown option: $arg (use --brew, --finder or --dry-run)" >&2; exit 1 ;;
  esac
done

run() { # prints the command; runs it unless --dry-run
  echo "+ $*"
  if ! $dry; then "$@"; fi
}

# The services settings to remove: one per Quick Action, plus the built-in
# services enable-builtin-services.sh switched on. Removing an entry puts the
# service back to the macOS default.
keys=(
  "com.apple.Terminal - New Terminal at Folder - newTerminalAtFolder"
  "com.apple.Terminal - New Terminal Tab at Folder - newTerminalTabAtFolder"
)

for wf in quick-actions/*.workflow; do
  name=$(basename "$wf" .workflow)
  keys+=("(null) - $name - runWorkflowAsService")
  if [[ -e "$HOME/Library/Services/$name.workflow" ]]; then
    run rm -rf "$HOME/Library/Services/$name.workflow"
  fi
done

# defaults can't delete one key inside a dictionary, so edit an exported copy
# and import it: writing pbs.plist directly could be overwritten by macOS.
tmp=$(mktemp -d)
trap 'rm -rf "${tmp:?}"' EXIT
plist="$tmp/pbs.plist"
if defaults export pbs "$plist" 2>/dev/null; then
  changed=false
  for key in "${keys[@]}"; do
    if /usr/libexec/PlistBuddy -c "Print ':NSServicesStatus:$key'" "$plist" >/dev/null 2>&1; then
      echo "+ remove services setting: $key"
      /usr/libexec/PlistBuddy -c "Delete ':NSServicesStatus:$key'" "$plist"
      changed=true
    fi
  done
  if $changed; then
    run defaults import pbs "$plist"
    run /System/Library/CoreServices/pbs -flush
  fi
fi

if $brew; then
  # brew refuses to remove a package another installed package depends on.
  # Last to first, as later ones need earlier ones (imagemagick needs webp).
  while read -r formula; do
    if brew list --formula "$formula" >/dev/null 2>&1; then
      run brew uninstall "$formula" </dev/null || echo "  kept $formula: something else needs it"
    fi
  done < <(awk -F'"' '/^brew /{print $2}' Brewfile | tail -r)
  echo "Their own dependencies stay installed: brew autoremove removes ones nothing needs."
fi

if $finder; then
  # Deleting a setting puts back the macOS default. ~/Screenshots is left,
  # as it may hold screenshots.
  for setting in "com.apple.finder ShowPathbar" "com.apple.finder ShowStatusBar" \
    "NSGlobalDomain AppleShowAllExtensions" "com.apple.finder FXDefaultSearchScope" \
    "com.apple.screencapture location" "com.apple.screencapture type"; do
    read -r domain key <<<"$setting"
    if defaults read "$domain" "$key" >/dev/null 2>&1; then
      run defaults delete "$domain" "$key"
    fi
  done
  run killall Finder SystemUIServer || true
fi

if $dry; then
  echo "Dry run: nothing was changed"
else
  echo "Done. Restart Finder (killall Finder) if removed actions still show in its menu."
fi
