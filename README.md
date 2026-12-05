# macOS Utilities

Small utilities for macOS. Each one appears in Finder when you right-click a file.

| Utility | What it does | Needs |
|---------|--------------|-------|
| Convert to WebP | Right-click images → **Quick Actions → Convert to WebP**. Saves a `.webp` (quality 80) next to each original. | `webp` |
| New Terminal at Folder | Right-click a folder → **New Terminal at Folder** or **New Terminal Tab at Folder**. Built into macOS but off by default; `enable-builtin-services.sh` turns it on. | — |

## Install

```bash
git clone https://github.com/prule/macos-utilities.git
cd macos-utilities
./install-deps.sh   # installs the Homebrew packages in Brewfile
./install.sh        # copies the Quick Actions into ~/Library/Services and turns on the built-in services
```

You need [Homebrew](https://brew.sh) first. If a Quick Action does not show in the right-click menu, look under **Services**, or turn it on in **System Settings → Keyboard → Keyboard Shortcuts → Services**.

If you downloaded the repo as a zip and not with `git clone`, macOS may block the workflows. To unblock them:

```bash
xattr -dr com.apple.quarantine ~/Library/Services/*.workflow
```

## Built-in services

Some useful right-click items ship with macOS but are turned off. `enable-builtin-services.sh` turns them on by writing to `~/Library/Preferences/pbs.plist`, the same setting as ticking them in **System Settings → Keyboard → Keyboard Shortcuts → Services**. Services you have already set keep their settings. To add another, tick it once in System Settings, find its name with `defaults read pbs NSServicesStatus`, and add the name to the script.

## Add or change a utility

1. Make or edit the Quick Action in Automator. Automator saves it to `~/Library/Services/`.
2. Copy the `.workflow` folder into `quick-actions/`.
3. Add any Homebrew package it needs to `Brewfile`, and a row to the table above.
4. In the shell script, set PATH so Homebrew tools are found on both Apple Silicon and Intel:
   `export PATH="/opt/homebrew/bin:/usr/local/bin:$PATH"`

The shell script is stored inside `Contents/document.wflow`, so review changes there with `git diff`.

## Checks

`./test.sh` runs shellcheck on every script, including the scripts inside the workflows, and checks that each workflow plist parses. CI runs it on every push. To run it before each commit:

```bash
git config core.hooksPath .githooks
```
