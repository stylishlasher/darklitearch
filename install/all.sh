#!/usr/bin/env bash
set -euo pipefail

root_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

if [[ ${EUID:-$(id -u)} -eq 0 ]]; then
  printf 'error: run this installer as a regular user\n' >&2
  exit 1
fi

"$root_dir/install/packages.sh"
sudo "$root_dir/install/config/all.sh"
"$root_dir/install/user/all.sh"

printf '\nDarkLiteArch is installed. Start a new session with the DarkLiteArch entry.\n'
