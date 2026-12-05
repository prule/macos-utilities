#!/usr/bin/env bash
# name: Convert to WebP
# accepts: image
out_name() { printf '%s\n' "${1%.*}.webp"; }
cwebp_opts() { :; }
# include: lib/webp.sh
