#!/usr/bin/env bash
set -euo pipefail

root_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
package_file="$root_dir/install/packages/dla-desktop.packages"
aur_package_file="$root_dir/install/packages/dla-aur.packages"

read_package_list() {
  local source_file="$1"
  if [[ ! -r "$source_file" ]]; then
    printf 'error: package list not found: %s\n' "$source_file" >&2
    exit 1
  fi

  sed -e 's/[[:space:]]*#.*$//' -e '/^[[:space:]]*$/d' "$source_file"
}

mapfile -t packages < <(read_package_list "$package_file")
mapfile -t aur_packages < <(read_package_list "$aur_package_file")

if [[ ${#packages[@]} -eq 0 ]]; then
  printf 'error: official package list is empty\n' >&2
  exit 1
fi

if [[ ${#aur_packages[@]} -eq 0 ]]; then
  printf 'error: AUR package list is empty\n' >&2
  exit 1
fi

sudo pacman -Syu --needed "${packages[@]}"

# Build tools are needed only while yay and the AUR packages are built.  They
# are intentionally absent from the permanent desktop package list.
temporary_build_packages=(base-devel git)
for package_name in "${temporary_build_packages[@]}"; do
  if pacman -Qq "$package_name" >/dev/null 2>&1; then
    printf -v "had_${package_name//-/_}" '1'
  else
    printf -v "had_${package_name//-/_}" '0'
  fi
done

sudo pacman -S --needed --asdeps --noconfirm "${temporary_build_packages[@]}"

if ! command -v yay >/dev/null 2>&1; then
  yay_build_dir="$(mktemp -d)"
  trap 'rm -rf "$yay_build_dir"' EXIT
  git clone --depth 1 https://aur.archlinux.org/yay-bin.git \
    "$yay_build_dir/yay-bin"
  makepkg --dir "$yay_build_dir/yay-bin" -C -si --noconfirm
  rm -rf "$yay_build_dir"
  trap - EXIT
fi

yay -S --needed --noconfirm "${aur_packages[@]}"

cleanup_candidates=()
if [[ "${had_base_devel:-0}" != "1" ]]; then
  cleanup_candidates+=(base-devel)
fi
if [[ "${had_git:-0}" != "1" ]]; then
  cleanup_candidates+=(git)
fi
if [[ ${#cleanup_candidates[@]} -gt 0 ]]; then
  sudo pacman -Rns --asdeps --noconfirm "${cleanup_candidates[@]}"
fi
