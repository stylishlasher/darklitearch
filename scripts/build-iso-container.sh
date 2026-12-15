#!/usr/bin/env bash
set -euo pipefail

source_dir="${DLA_SOURCE_DIR:-/build}"
local_repo_dir="${DLA_LOCAL_REPO_DIR:-/input-repo}"
build_root="${DLA_ISO_WORK_DIR:-/work/darklitearch-iso}"
profile_dir="$build_root/profile"
work_dir="$build_root/work"
output_dir="${DLA_ISO_OUTPUT_DIR:-/out}"

[[ -d "$source_dir/iso/profiles/releng" ]] || {
  printf 'error: DarkLiteArch ISO profile not found in %s\n' "$source_dir" >&2
  exit 1
}
[[ -d "$local_repo_dir" ]] || {
  printf 'error: local package repository not found: %s\n' "$local_repo_dir" >&2
  exit 1
}
[[ -f "$local_repo_dir/dla-local.db.tar.zst" ]] || {
  printf 'error: local package database is missing\n' >&2
  exit 1
}

rm -rf "$build_root"
install -d -m 0755 "$build_root" "$output_dir"
cp -a "$source_dir/iso/profiles/releng" "$profile_dir"
rm -rf "$profile_dir/airootfs/dla-local-repo"
install -d -m 0755 "$profile_dir/airootfs/dla-local-repo"
cp -a "$local_repo_dir/." "$profile_dir/airootfs/dla-local-repo/"

rm -f -- "$output_dir"/darklitearch-*.iso
mkarchiso -v \
  -w "$work_dir" \
  -o "$output_dir" \
  "$profile_dir"

mapfile -t built_isos < <(
  find "$output_dir" -maxdepth 1 -type f -name 'darklitearch-*.iso' | sort
)
[[ ${#built_isos[@]} -eq 1 ]] || {
  printf 'error: expected one DarkLiteArch ISO, found %d\n' "${#built_isos[@]}" >&2
  exit 1
}
built_iso="${built_isos[0]}"

cp -f "$built_iso" "$output_dir/darklitearch.iso"
(
  cd "$output_dir"
  sha256sum darklitearch.iso > darklitearch.iso.sha256
)

printf 'Built %s\n' "$output_dir/darklitearch.iso"
cat "$output_dir/darklitearch.iso.sha256"
