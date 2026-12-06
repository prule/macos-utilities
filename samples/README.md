# Samples

Files to try each Quick Action on. Right-click one in Finder and choose it under **Quick Actions**.

| File | Try |
|------|-----|
| `photo.jpg` | **Convert to WebP**; **Convert to WebP (800px wide)**, which shrinks it from 1600px to 800px; **Round Corners**, which saves a PNG, as JPEG has no transparency; **Strip Metadata**, which removes its camera, date and GPS tags (`exiftool photo.jpg` shows them before and after) |
| `screenshot with spaces.png` | **Convert to WebP** and **Round Corners**, on a name with spaces |
| `small.png` | **Convert to WebP (800px wide)**: it stays 400px wide, as the action only shrinks |
| `phone photo.heic` | **Convert to WebP**: `cwebp` cannot read HEIC, so it goes through `sips` first |
| `animation.gif` | **Convert to WebP**, which keeps the first frame |
| `clip.mp4` | **Convert to GIF** |
| `document.pdf` | **Shrink PDF**: its 300 dpi image becomes 150 dpi, about 1.2 MB down to 75 KB |
| `notes.txt` | **Copy Contents**, **Copy SHA-256**, **Open in VS Code** |
| `Project Folder` | **Clean Zip** and **Clean Zip (Timestamped)**; **Copy Contents** on `photo.jpg` instead shows it refusing a binary file |

Select several files to try an action on more than one at once.

To try **Remove Quarantine**, mark a file as downloaded first, then check the flag is gone:

```bash
xattr -w com.apple.quarantine "0081;00000000;Safari;" notes.txt
xattr -p com.apple.quarantine notes.txt   # prints the flag
```

What the actions make is ignored by git. Strip Metadata changes `photo.jpg` in place. To put the folder back as it was:

```bash
git checkout -- . && git clean -fdX .
```
