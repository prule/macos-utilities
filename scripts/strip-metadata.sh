#!/usr/bin/env bash
# name: Strip Metadata
# accepts: image
# Removes location, camera and date tags in place. Keeps orientation and the
# colour profile so the photo still displays the same.
exiftool -q -overwrite_original -all= -tagsFromFile @ -Orientation -ICC_Profile "$@"
notify "Stripped metadata from $# image(s)"
