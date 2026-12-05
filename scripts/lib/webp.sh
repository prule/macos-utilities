# shellcheck shell=bash
# Converts each selected image to WebP. Before including, define
#   out_name <image>                the output path for an image
#   cwebp_opts <image>              prints extra cwebp options, space-separated
# cwebp reads only PNG, JPEG, TIFF and WebP, but Finder offers the action for
# any image, so others (HEIC, GIF, BMP...) go through a temporary PNG from sips.
# A file that fails doesn't stop the rest; the action fails at the end instead.

to_webp() { # to_webp <image> <output>
  local in=$1 out=$2 src=$1 tmp="" rc=0 opts
  case $(printf %s "${in##*.}" | tr '[:upper:]' '[:lower:]') in
    png | jpg | jpeg | tif | tiff | webp) ;;
    *)
      tmp=$(mktemp -d)
      src="$tmp/image.png"
      sips -s format png "$in" --out "$src" >/dev/null || rc=$?
      ;;
  esac
  if ((rc == 0)); then
    opts=$(cwebp_opts "$src")
    # shellcheck disable=SC2086 # opts are our own words, split on purpose
    cwebp -quiet -q 80 $opts "$src" -o "$out" || rc=$?
  fi
  if [[ -n $tmp ]]; then rm -rf "${tmp:?}"; fi
  return "$rc"
}

converted=0
failed=""
for f in "$@"; do
  if to_webp "$f" "$(out_name "$f")"; then
    converted=$((converted + 1))
  else
    failed="$failed ${f##*/}"
  fi
done

if [[ -n $failed ]]; then
  notify "Converted $converted of $# image(s). Failed:$failed"
  exit 1
fi
notify "Converted $# image(s)"
