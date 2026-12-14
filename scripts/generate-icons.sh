#!/usr/bin/env bash
set -euo pipefail

root_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
source_file="${1:-$root_dir/logo.svg}"
output_dir="${2:-$root_dir/icons}"

if ! command -v rsvg-convert >/dev/null 2>&1; then
  printf 'error: rsvg-convert is required (install librsvg on Arch Linux)\n' >&2
  exit 1
fi

if [[ ! -f "$source_file" ]]; then
  printf 'error: source SVG not found: %s\n' "$source_file" >&2
  exit 1
fi

mkdir -p "$output_dir"

for size in 16 24 32 48 64 128 256 512 1024; do
  rsvg-convert \
    --width "$size" \
    --height "$size" \
    --background-color none \
    --output "$output_dir/${size}x${size}.png" \
    "$source_file"
done

rsvg-convert \
  --width 512 \
  --height 512 \
  --background-color none \
  --output "$root_dir/icon.png" \
  "$source_file"

printf 'Generated DarkLiteArch icons in %s and %s\n' "$output_dir" "$root_dir/icon.png"
