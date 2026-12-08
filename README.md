# macOS Utilities

Small utilities for macOS. Most appear in Finder when you right-click a file, under **Quick Actions**.

![Finder's right-click menu on photo.jpg in samples, with the Quick Actions submenu open: macOS's own actions, then Clean Zip, Clean Zip (Timestamped), Convert to WebP, Convert to WebP (800px wide), Copy Contents, Copy SHA-256, Open in VS Code, Remove Quarantine, Round Corners and Strip Metadata](docs/quick-actions.webp)

The menu lists the actions that fit what you right-click: this is an image, so Convert to GIF (videos) and Shrink PDF (PDFs) are not shown.

| Utility | Right-click | What it does | Needs |
|---------|-------------|--------------|-------|
| Convert to WebP | images | Saves a `.webp` (quality 80) next to each image. HEIC, GIF and other formats `cwebp` cannot read go through `sips` first. | `webp` |
| Convert to WebP (800px wide) | images | Same, at most 800px wide, saved as `<name>-800w.webp`. Smaller images keep their size. | `webp` |
| Open in VS Code | files, folders | Opens the selection in Visual Studio Code. | VS Code |
| Copy Contents | files | Copies the text of the selected files to the clipboard. Refuses binary files. | |
| Copy SHA-256 | files | Copies the file's SHA-256 checksum to the clipboard. With several files, copies `checksum  name` lines. | |
| Clean Zip | files, folders | Zips the selection next to it, without `.DS_Store` and `._` files. One item makes `<name>.zip`; several make `Archive.zip`. Never overwrites: adds ` 2`, ` 3`… | |
| Clean Zip (Timestamped) | files, folders | Same, named `<name>-YYYYMMDD-HHMMSS.zip`. | |
| Remove Quarantine | files, folders | Clears the "downloaded from the internet" flag that makes macOS refuse to open an app or script. | |
| Round Corners | images | Saves `<name>-rounded.<ext>` with transparent rounded corners (radius 4% of the shorter side). PNG and WebP keep their format; others become PNG. | `imagemagick` |
| Strip Metadata | images | Removes location, camera and date tags **in place**. Keeps orientation and colour profile. | `exiftool` |
| Convert to GIF | videos | Saves a `.gif` next to the video: 12 fps, at most 800px wide. | `ffmpeg` |
| Shrink PDF | PDFs | Saves `<name>-small.pdf` with images at 150 dpi, only if that is smaller. | `ghostscript` |
| New Terminal at Folder | folders | Built into macOS but off by default; `install.sh` turns it on. Shown directly in the right-click menu. | |

Each action shows a notification with its result, through `terminal-notifier`. macOS asks once whether to allow its notifications: `install.sh` sends one so the question comes up straight away. Without `terminal-notifier` the actions fall back to `osascript`, whose notifications macOS treats as Script Editor's and drops unless Script Editor is allowed in **System Settings → Notifications**. If an action fails, Automator shows an alert with the error.

`finder-defaults.sh` is separate: it shows the path bar and status bar, always shows file extensions, makes Finder search the current folder, and saves screenshots as PNG in `~/Screenshots`. These are preferences, so `install.sh` does not run it: run it yourself if you want them.

## Install

```bash
git clone https://github.com/prule/macos-utilities.git
cd macos-utilities
./install-deps.sh   # installs the Homebrew packages in Brewfile
./install.sh        # installs the Quick Actions and turns on the built-in services
./finder-defaults.sh  # optional
```

You need [Homebrew](https://brew.sh) first.

`install.sh` hands each new or changed Quick Action to macOS's own installer, which asks you to click **Install** (or **Replace**) once per action. Finder only shows a Quick Action that was installed this way, or opened and saved in Automator: one copied into `~/Library/Services` by hand is registered and can be ticked in System Settings, but never appears in the menu. `./install.sh --all` installs every action again, for example if some were copied in by an older version of this script.

To try the actions, use the files in [`samples/`](samples/README.md): it has an image, video, PDF, text file and folder for each one.

If a Quick Action still does not show in the right-click menu, restart Finder (`killall Finder`), and check it is ticked under **Quick Actions → Customize…** in the right-click menu.

If you downloaded the repo as a zip and not with `git clone`, macOS may block the workflows. To unblock them:

```bash
xattr -dr com.apple.quarantine ~/Library/Services/*.workflow
```

## Uninstall

```bash
./uninstall.sh --dry-run   # shows what it would remove, changes nothing
./uninstall.sh             # removes the Quick Actions and their settings
```

`uninstall.sh` deletes this repo's Quick Actions from `~/Library/Services` and removes their settings, and the settings that turned on New Terminal at Folder and New Terminal Tab at Folder, which puts those back to the macOS default (off). Other services are left alone. Two options undo more, and can be combined:

- `--brew` uninstalls the Brewfile's Homebrew packages, last to first, keeping any that other installed packages need. Their own dependencies stay: `brew autoremove` removes the ones nothing needs. Leave this out if you use the tools yourself.
- `--finder` deletes the settings `finder-defaults.sh` wrote, which puts back the macOS defaults, and restarts Finder. `~/Screenshots` is kept, as it may hold screenshots.

Restart Finder (`killall Finder`) if a removed action still shows in its menu.

## Built-in services

Some useful right-click items ship with macOS but are turned off. `enable-builtin-services.sh` turns them on by writing to `~/Library/Preferences/pbs.plist`, the same setting as ticking them in **System Settings → Keyboard → Keyboard Shortcuts → Services**. Services you have already set keep their settings. To add another, tick it once in System Settings, find its name with `defaults read pbs NSServicesStatus`, and add the name to the script.

## Add or change a Quick Action

Each Quick Action is a shell script in `scripts/`. `tools/build.py` (`./run build`) turns every script into a `.workflow` bundle in `quick-actions/`, so you never edit the bundles.

1. Add `scripts/<name>.sh` with two header lines:
   ```bash
   #!/usr/bin/env bash
   # name: Convert to WebP
   # accepts: image
   for f in "$@"; do
     cwebp -quiet -q 80 "$f" -o "${f%.*}.webp"
   done
   notify "Converted $# image(s)"
   ```
   - `name` is the menu text.
   - `accepts` is what Finder offers it for: `image`, `movie`, `pdf`, `file`, `folder` or `any`.
   - The selected items arrive as `"$@"`.
   - `scripts/lib/prelude.sh` runs first. It sets `set -euo pipefail`, puts Homebrew on PATH, and defines `notify "<text>"`.
   - `# include: lib/<file>.sh` pastes in a shared file, as the two zip actions do.
   - Automator runs `/bin/bash`, which is bash 3.2: no associative arrays, `mapfile` or `${var,,}`, and an empty `"${array[@]}"` fails under `set -u`.
2. Add any Homebrew package it needs to `Brewfile`, and a row to the table above.
3. Run `./run dev`: it builds the bundles and installs the new or changed ones, so you can try it.
4. Run `./run test` and commit the script and the built bundle together.

`./run` alone lists every task. `tools/build.py` needs Python 3.9 or later (`xcode-select --install` provides it on a Mac).

## Checks

`./run test` rebuilds `quick-actions/`, then `./run verify` checks without rewriting anything. Both:

- run shellcheck on every script, including the full script inside each workflow
- fail if `quick-actions/` is not what `./run build` makes from `scripts/`
- run the two zip actions on test files, then every action on a copy of `samples/`, and checks each result. `pbcopy`, `pbpaste` and `open` are replaced by stand-ins, so the tests leave the clipboard alone and open nothing. An action whose tools are not installed is skipped and listed at the end

CI runs `./run verify` on Linux, where it does only shellcheck and the build check: the actions need macOS, and GitHub's macOS runners cost too many Actions minutes. So the actions are tested locally. Before merging, run `REQUIRE_ALL_TESTS=1 ./run verify`, which turns a skipped action into a failure, so every action is tested. To run `./run verify` before each commit:

```bash
./run setup
```
