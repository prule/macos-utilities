#!/usr/bin/env bash
# Installs each Quick Action that is new or changed, through macOS's own
# installer: it asks "Install" for each one. Finder shows a Quick Action only
# once macOS has approved it like this; a copy made with cp is never shown.
#   ./install.sh         install new and changed actions
#   ./install.sh --all   install every action again
set -euo pipefail
cd "$(dirname "$0")"

dest="$HOME/Library/Services"
mkdir -p "$dest"

# Ticks each action in System Settings > Keyboard > Keyboard Shortcuts > Services
on='{ presentation_modes = { ContextMenu = 1; FinderPreview = 1; ServicesMenu = 1; TouchBar = 1; }; }'

# The installer moves the bundle it is given, so it gets a copy. The copy stays
# in $TMPDIR: open returns before the installer has moved it.
staging=$(mktemp -d)

count=0
for wf in quick-actions/*.workflow; do
  name=$(basename "$wf")
  if [[ ${1:-} != --all ]] && diff -rq "$wf" "$dest/$name" >/dev/null 2>&1; then
    continue
  fi
  cp -R "$wf" "$staging/"
  defaults write pbs NSServicesStatus -dict-add "\"(null) - ${name%.workflow} - runWorkflowAsService\"" "$on"
  open "$staging/$name"
  echo "Asked to install $name"
  count=$((count + 1))
done

if ((count == 0)); then
  echo "All Quick Actions are up to date (./install.sh --all installs them again)"
else
  echo "Click Install (or Replace) in each of the $count dialog(s)"
fi

./enable-builtin-services.sh

# The first notification makes macOS ask whether to allow terminal-notifier.
# The actions use it to say they have finished, so click Allow.
if command -v terminal-notifier >/dev/null; then
  terminal-notifier -title "macOS Utilities" -message "Quick Actions installed" -group macos-utilities
fi
