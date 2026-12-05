#!/usr/bin/env bash
# Checks the repo: shellcheck on every script, including the scripts inside the
# Quick Actions, and every workflow plist parses.
set -euo pipefail
cd "$(dirname "$0")"

shellcheck ./*.sh .githooks/*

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
