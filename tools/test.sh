#!/usr/bin/env bash
# Checks the repo: shellcheck on every script, including the scripts inside the
# Quick Actions; quick-actions/ is built from scripts/; and every action works on
# test files and on samples/.
#   ./run test / verify     everything (needs macOS)
#   tools/test.sh --static  shellcheck and the build check only; runs anywhere (CI uses this)
set -euo pipefail
cd "$(dirname "$0")/.."

shellcheck ./*.sh run tools/*.sh .githooks/*
python3 tools/build.py --check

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

# The rest runs the actions, which need macOS (sips, xattr, the Brewfile's tools). CI runs on
# Linux and stops here: GitHub's macOS runners cost too many Actions minutes.
if [[ ${1:-} == --static ]]; then
  echo "ok  static checks (actions not run)"
  exit 0
fi

# Run the actions' embedded scripts as Finder would, with notifications stubbed out.
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
mkdir -p "$tmp/work/My Folder"
touch "$tmp/work/My Folder/keep.txt" "$tmp/work/My Folder/.DS_Store" "$tmp/work/My Folder/._keep.txt" "$tmp/work/b.txt"

run() { # run <workflow name> <files...>
  local script
  script=$(python3 -c 'import plistlib,sys; print(plistlib.load(open(sys.argv[1],"rb"))["actions"][0]["action"]["ActionParameters"]["COMMAND_STRING"])' \
    "quick-actions/$1.workflow/Contents/document.wflow")
  shift
  NO_NOTIFY=1 bash -c "$script" bash "$@"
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

# Run every action on a copy of samples/. An action whose tools are missing
# (CI's Ubuntu has no sips, cwebp or exiftool) is skipped, not failed.
s="$tmp/samples"
cp -R samples "$s"
# Stand-ins that record what they get: the tests leave the clipboard alone,
# open nothing, and work where pbcopy does not exist.
mkdir -p "$tmp/bin"
cat >"$tmp/bin/pbcopy" <<EOF
#!/bin/sh
cat >"$tmp/clipboard"
EOF
cat >"$tmp/bin/pbpaste" <<EOF
#!/bin/sh
cat "$tmp/clipboard"
EOF
cat >"$tmp/bin/open" <<EOF
#!/bin/sh
printf '%s\n' "\$@" >"$tmp/opened"
EOF
chmod +x "$tmp/bin/"*
export PATH="$tmp/bin:$PATH"

skipped=""
needs() { # needs <action> <tool|macOS>...: true if all are here, else notes a skip
  local action=$1 t
  shift
  for t in "$@"; do
    if [[ $t == macOS ]]; then
      [[ $(uname) == Darwin ]] && continue
    elif command -v "$t" >/dev/null; then
      continue
    fi
    skipped="$skipped, $action (no $t)"
    return 1
  done
}
width() { sips -g pixelWidth "$1" | awk '/pixelWidth/ {print $2}'; }
is_webp() { [[ $(head -c 12 "$1" | tail -c 4) == WEBP ]] || fail "$1 is not a WebP image"; }

if needs "Convert to WebP" cwebp sips; then
  run "Convert to WebP" "$s/photo.jpg" "$s/screenshot with spaces.png" "$s/phone photo.heic" "$s/animation.gif" "$s/small.png"
  for f in photo "screenshot with spaces" "phone photo" animation small; do
    [[ -f "$s/$f.webp" ]] || fail "Convert to WebP did not create '$f.webp'"
    is_webp "$s/$f.webp"
  done
  [[ $(width "$s/photo.webp") == 1600 ]] || fail "Convert to WebP changed photo.webp's width"
  echo "ok  Convert to WebP"
fi

if needs "Convert to WebP (800px wide)" cwebp sips; then
  run "Convert to WebP (800px wide)" "$s/photo.jpg" "$s/small.png"
  [[ $(width "$s/photo-800w.webp") == 800 ]] || fail "photo-800w.webp is not 800px wide"
  [[ $(width "$s/small-800w.webp") == 400 ]] || fail "small-800w.webp was resized: it should stay 400px"
  echo "ok  Convert to WebP (800px wide)"
fi

if needs "Round Corners" magick; then
  run "Round Corners" "$s/photo.jpg" "$s/screenshot with spaces.png"
  [[ -f "$s/photo-rounded.png" ]] || fail "Round Corners did not save the JPEG as photo-rounded.png"
  [[ -f "$s/screenshot with spaces-rounded.png" ]] || fail "Round Corners did not create 'screenshot with spaces-rounded.png'"
  # fx prints 1 when true; the corner pixel keeps a trace of anti-aliasing
  check() { magick "$s/photo-rounded.png" -format "%[fx:$1]" info:; }
  [[ $(check 'p{0,0}.a < 0.1') == 1 && $(check 'p{800,500}.a == 1') == 1 ]] ||
    fail "Round Corners: corner should be clear and centre opaque"
  echo "ok  Round Corners"
fi

if needs "Convert to GIF" ffmpeg; then
  run "Convert to GIF" "$s/clip.mp4"
  [[ $(head -c 6 "$s/clip.gif") == GIF89a ]] || fail "Convert to GIF did not create clip.gif"
  echo "ok  Convert to GIF"
fi

if needs "Shrink PDF" gs macOS; then
  run "Shrink PDF" "$s/document.pdf"
  [[ -f "$s/document-small.pdf" ]] || fail "Shrink PDF did not create document-small.pdf"
  (($(stat -f %z "$s/document-small.pdf") < $(stat -f %z "$s/document.pdf"))) ||
    fail "document-small.pdf is not smaller"
  echo "ok  Shrink PDF"
fi

if needs "Copy Contents" file; then
  run "Copy Contents" "$s/notes.txt"
  cmp -s "$tmp/clipboard" "$s/notes.txt" || fail "Copy Contents did not copy notes.txt"
  if run "Copy Contents" "$s/photo.jpg" 2>/dev/null; then fail "Copy Contents copied a binary file"; fi
  cmp -s "$tmp/clipboard" "$s/notes.txt" || fail "Copy Contents changed the clipboard for a binary file"
  echo "ok  Copy Contents"
fi

if needs "Copy SHA-256" shasum; then
  run "Copy SHA-256" "$s/notes.txt"
  [[ $(cat "$tmp/clipboard") == "$(shasum -a 256 "$s/notes.txt" | cut -d ' ' -f 1)" ]] ||
    fail "Copy SHA-256 copied the wrong checksum"
  run "Copy SHA-256" "$s/notes.txt" "$s/small.png"
  [[ $(cat "$tmp/clipboard") == *"  notes.txt"*"  small.png" ]] || fail "Copy SHA-256 of two files lacks 'checksum  name' lines"
  echo "ok  Copy SHA-256"
fi

run "Open in VS Code" "$s/notes.txt"
[[ $(cat "$tmp/opened") == $'-a\nVisual Studio Code\n'"$s/notes.txt" ]] || fail "Open in VS Code ran: $(cat "$tmp/opened")"
echo "ok  Open in VS Code"

if needs "Remove Quarantine" xattr macOS; then
  xattr -w com.apple.quarantine "0081;00000000;Safari;" "$s/notes.txt"
  run "Remove Quarantine" "$s/notes.txt"
  if xattr -p com.apple.quarantine "$s/notes.txt" >/dev/null 2>&1; then fail "Remove Quarantine left the flag"; fi
  echo "ok  Remove Quarantine"
fi

run "Clean Zip" "$s/Project Folder"
[[ $(unzip -Z1 "$s/Project Folder.zip") == *"Project Folder/assets/logo.png"* ]] || fail "Clean Zip of Project Folder is missing assets/logo.png"
echo "ok  Clean Zip on samples"

# Last, as it changes photo.jpg in place
if needs "Strip Metadata" exiftool; then
  run "Strip Metadata" "$s/photo.jpg"
  [[ -z $(exiftool -s3 -Make -GPSLatitude -DateTimeOriginal "$s/photo.jpg") ]] || fail "Strip Metadata left camera, GPS or date tags"
  [[ -n $(exiftool -s3 -Orientation "$s/photo.jpg") ]] || fail "Strip Metadata removed the orientation"
  echo "ok  Strip Metadata"
fi

if [[ -n $skipped ]]; then
  # REQUIRE_ALL_TESTS=1 makes a missing tool fail instead of hiding a test (run it before merging)
  if [[ -n ${REQUIRE_ALL_TESTS:-} ]]; then fail "skipped: ${skipped#, }"; fi
  echo "skip ${skipped#, }"
fi
