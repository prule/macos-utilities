#!/usr/bin/env python3
"""Builds quick-actions/<Name>.workflow from each scripts/*.sh.

Each script starts with header comments:
    # name: Convert to WebP
    # accepts: image        (image, movie, pdf, file, folder or any)
A line `# include: lib/x.sh` is replaced by that file. scripts/lib/prelude.sh
is put before every script.

    ./run build                 write quick-actions/
    tools/build.py --check      exit 1 if quick-actions/ is out of date
"""
import filecmp
import plistlib
import shlex
import shutil
import sys
import tempfile
import uuid
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
SCRIPTS = ROOT / "scripts"
OUT = ROOT / "quick-actions"

FILES = "com.apple.Automator.fileSystemObject"

# accepts -> (Automator input type, file types Finder offers the action for)
ACCEPTS = {
    "image": (f"{FILES}.image", "public.image"),
    "movie": (f"{FILES}.movie", "public.movie"),
    "pdf": (f"{FILES}.PDF", "com.adobe.pdf"),
    "file": (FILES, "public.data"),
    "folder": (FILES, "public.folder"),
    "any": (FILES, "public.item"),
}


def body(path):
    """The file's lines without the shebang, with includes inlined."""
    lines = []
    for line in path.read_text().splitlines():
        if line.startswith(("#!", "# shellcheck shell=")):
            continue
        if line.startswith("# include: "):
            lines += body(SCRIPTS / line.removeprefix("# include: ").strip())
        else:
            lines.append(line)
    return lines


def parse(path):
    meta, rest = {}, []
    for line in body(path):
        key, sep, value = line.removeprefix("# ").partition(": ")
        if not rest and sep and key in ("name", "accepts"):
            meta[key] = value.strip()
        else:
            rest.append(line)
    if set(meta) != {"name", "accepts"} or meta["accepts"] not in ACCEPTS:
        sys.exit(f"{path}: needs '# name:' and '# accepts: {'|'.join(ACCEPTS)}' headers")
    prelude = "\n".join(body(SCRIPTS / "lib" / "prelude.sh"))
    script = f"title={shlex.quote(meta['name'])}\n{prelude}\n" + "\n".join(rest).strip() + "\n"
    return meta["name"], meta["accepts"], script


def workflow(name, accepts, script):
    input_type, file_type = ACCEPTS[accepts]
    # Fixed UUIDs, so rebuilding an unchanged script changes nothing
    u = lambda part: str(uuid.uuid5(uuid.NAMESPACE_URL, f"macos-utilities/{name}/{part}")).upper()
    params = ["COMMAND_STRING", "CheckedForUserDefaultShell", "inputMethod", "shell", "source"]
    action = {
        "AMAccepts": {"Container": "List", "Optional": True, "Types": ["com.apple.cocoa.string"]},
        "AMActionVersion": "2.0.3",
        "AMApplication": ["Automator"],
        "AMParameterProperties": {p: {} for p in params},
        "AMProvides": {"Container": "List", "Types": ["com.apple.cocoa.string"]},
        "ActionBundlePath": "/System/Library/Automator/Run Shell Script.action",
        "ActionName": "Run Shell Script",
        "ActionParameters": {
            "COMMAND_STRING": script,
            "CheckedForUserDefaultShell": True,
            "inputMethod": 1,  # 1 = pass input as arguments
            "shell": "/bin/bash",
            "source": "",
        },
        "BundleIdentifier": "com.apple.RunShellScript",
        "CFBundleVersion": "2.0.3",
        "CanShowSelectedItemsWhenRun": False,
        "CanShowWhenRun": True,
        "Category": ["AMCategoryUtilities"],
        "Class Name": "RunShellScriptAction",
        "InputUUID": u("input"),
        "Keywords": ["Shell", "Script", "Command", "Run", "Unix"],
        "OutputUUID": u("output"),
        "UUID": u("action"),
        "UnlocalizedApplications": ["Automator"],
        "isViewVisible": 1,
        "location": "309.000000:253.000000",
        "nibPath": "/System/Library/Automator/Run Shell Script.action/Contents/Resources/Base.lproj/main.nib",
    }
    document = {
        "AMApplicationBuild": "523",
        "AMApplicationVersion": "2.10",
        "AMDocumentVersion": "2",
        "actions": [{"action": action, "isViewVisible": 1}],
        "connectors": {},
        "workflowMetaData": {
            "applicationBundleIDsByPath": {},
            "applicationPaths": [],
            "inputTypeIdentifier": input_type,
            "outputTypeIdentifier": "com.apple.Automator.nothing",
            "presentationMode": 15,
            "processesInput": 0,
            "serviceInputTypeIdentifier": input_type,
            "serviceOutputTypeIdentifier": "com.apple.Automator.nothing",
            "serviceProcessesInput": 0,
            "systemImageName": "NSActionTemplate",
            "useAutomaticInputType": 0,
            "workflowTypeIdentifier": "com.apple.Automator.servicesMenu",
        },
    }
    info = {"NSServices": [{
        "NSBackgroundColorName": "background",
        "NSIconName": "NSActionTemplate",
        "NSMenuItem": {"default": name},
        "NSMessage": "runWorkflowAsService",
        "NSRequiredContext": {"NSApplicationIdentifier": "com.apple.finder"},
        "NSSendFileTypes": [file_type],
    }]}
    return document, info


def build(out):
    if out.exists():
        shutil.rmtree(out)
    for path in sorted(SCRIPTS.glob("*.sh")):
        name, accepts, script = parse(path)
        document, info = workflow(name, accepts, script)
        contents = out / f"{name}.workflow" / "Contents"
        contents.mkdir(parents=True)
        (contents / "document.wflow").write_bytes(plistlib.dumps(document))
        (contents / "Info.plist").write_bytes(plistlib.dumps(info))


def same(a, b):
    cmp = filecmp.dircmp(a, b)
    return not (cmp.left_only or cmp.right_only or cmp.diff_files or cmp.funny_files) and all(
        same(a / d, b / d) for d in cmp.common_dirs)


if __name__ == "__main__":
    if sys.argv[1:] == ["--check"]:
        with tempfile.TemporaryDirectory() as tmp:
            build(Path(tmp) / "quick-actions")
            if not OUT.exists() or not same(Path(tmp) / "quick-actions", OUT):
                sys.exit("quick-actions/ is out of date: run ./run build")
        print("ok  quick-actions/ matches scripts/")
    else:
        build(OUT)
        print(f"Built {len(list(OUT.iterdir()))} Quick Actions in quick-actions/")
