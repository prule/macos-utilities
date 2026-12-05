#!/usr/bin/env bash
# Checks the repo: shellcheck on every script, including the scripts inside the
# Quick Actions; quick-actions/ is built from scripts/; and the zip actions work.
set -euo pipefail
cd "$(dirname "$0")"

shellcheck ./*.sh .githooks/*
python3 build.py --check

python3 - <<'EOF'
import glob, plistlib, subprocess, sys

failed = False
for wf in sorted(glob.glob("quick-actions/*.workflow")):
    with open(f"{wf}/Contents/Info.plist", "rb") as fh:
        plistlib.load(fh)
    with open(f"{wf}/Contents/document.wflow", "rb") as fh:
        doc = plistlib.load(fh)
    for item in doc["actions"]:
        params = item["action"].get("ActionParameters", {})
        if "COMMAND_STRING" not in params:
            continue
        script = f"#!{params['shell']}\n{params['COMMAND_STRING']}"
        result = subprocess.run(["shellcheck", "-"], input=script, text=True)
        if result.returncode:
            print(f"shellcheck failed in {wf}", file=sys.stderr)
            failed = True
    print(f"ok  {wf}")
sys.exit(failed)
EOF

# Run the actions' embedded scripts as Finder would, with notifications stubbed out.
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
mkdir -p "$tmp/bin" "$tmp/work/My Folder"
printf '#!/bin/sh\n' >"$tmp/bin/osascript"
cp "$tmp/bin/osascript" "$tmp/bin/terminal-notifier"
chmod +x "$tmp/bin/osascript" "$tmp/bin/terminal-notifier"
touch "$tmp/work/My Folder/keep.txt" "$tmp/work/My Folder/.DS_Store" "$tmp/work/My Folder/._keep.txt" "$tmp/work/b.txt"

run() { # run <workflow name> <files...>
  local script
  script=$(python3 -c 'import plistlib,sys; print(plistlib.load(open(sys.argv[1],"rb"))["actions"][0]["action"]["ActionParameters"]["COMMAND_STRING"])' \
    "quick-actions/$1.workflow/Contents/document.wflow")
  shift
  PATH="$tmp/bin:$PATH" bash -c "$script" bash "$@"
}
fail() { echo "FAIL: $*" >&2; exit 1; }

run "Clean Zip" "$tmp/work/My Folder"
[[ -f "$tmp/work/My Folder.zip" ]] || fail "Clean Zip did not create 'My Folder.zip'"
listing=$(unzip -Z1 "$tmp/work/My Folder.zip")
[[ $listing == *"My Folder/keep.txt"* ]] || fail "zip is missing keep.txt"
[[ $listing != *.DS_Store* && $listing != *._keep* ]] || fail "zip has Finder junk: $listing"

run "Clean Zip" "$tmp/work/My Folder"
[[ -f "$tmp/work/My Folder 2.zip" ]] || fail "second Clean Zip did not create 'My Folder 2.zip'"

run "Clean Zip" "$tmp/work/My Folder" "$tmp/work/b.txt"
[[ -f "$tmp/work/Archive.zip" ]] || fail "Clean Zip of two items did not create Archive.zip"

run "Clean Zip (Timestamped)" "$tmp/work/b.txt"
compgen -G "$tmp/work/b.txt-[0-9][0-9][0-9][0-9][0-9][0-9][0-9][0-9]-[0-9][0-9][0-9][0-9][0-9][0-9].zip" >/dev/null ||
  fail "Clean Zip (Timestamped) did not create b.txt-YYYYMMDD-HHMMSS.zip"

echo "ok  zip actions"

# Round Corners needs ImageMagick 7 (magick), which CI's Ubuntu image lacks
if command -v magick >/dev/null; then
  magick -size 100x50 xc:red "$tmp/work/red.jpg"
  run "Round Corners" "$tmp/work/red.jpg"
  [[ -f "$tmp/work/red-rounded.png" ]] || fail "Round Corners did not create red-rounded.png"
  # fx prints 1 when true; the corner pixel keeps a trace of anti-aliasing
  check() { magick "$tmp/work/red-rounded.png" -format "%[fx:$1]" info:; }
  [[ $(check 'p{0,0}.a < 0.1') == 1 && $(check 'p{50,25}.a == 1') == 1 ]] ||
    fail "Round Corners: corner should be clear and centre opaque"
  echo "ok  Round Corners"
else
  echo "skip Round Corners (no magick)"
fi
