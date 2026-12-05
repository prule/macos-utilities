# shellcheck shell=bash
# Put before every Quick Action by build.py, after it sets $title.
# Automator runs /bin/bash 3.2 with a bare PATH: no Homebrew, no bash 4 features.
set -euo pipefail
export PATH="/opt/homebrew/bin:/usr/local/bin:$PATH"

# Shows a notification titled with the action's name. Text goes in as
# arguments, so quotes in file names can't break the AppleScript.
notify() {
  osascript -e 'on run argv' -e 'display notification (item 2 of argv) with title (item 1 of argv)' -e 'end run' "$title" "$1" >/dev/null
}
