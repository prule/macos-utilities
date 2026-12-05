# shellcheck shell=bash
# Put before every Quick Action by build.py, after it sets $title.
# Automator runs /bin/bash 3.2 with a bare PATH: no Homebrew, no bash 4 features.
set -euo pipefail
export PATH="/opt/homebrew/bin:/usr/local/bin:$PATH"

# Shows a notification titled with the action's name. terminal-notifier is
# its own app, so macOS asks once to allow it; osascript's notifications count
# as Script Editor's, which macOS drops without asking. Text goes in as
# arguments, so quotes in file names can't break the AppleScript.
# test.sh sets NO_NOTIFY=1: PATH can't stub these, as Homebrew's folders come first.
notify() {
  if [[ -n ${NO_NOTIFY:-} ]]; then
    return
  elif command -v terminal-notifier >/dev/null; then
    terminal-notifier -title "$title" -message "$1" -group "$title" >/dev/null
  else
    osascript -e 'on run argv' -e 'display notification (item 2 of argv) with title (item 1 of argv)' -e 'end run' "$title" "$1" >/dev/null
  fi
}
