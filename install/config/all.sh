#!/usr/bin/env bash
set -euo pipefail

root_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"

if [[ ${EUID:-$(id -u)} -ne 0 ]]; then
  printf 'error: system configuration must run as root\n' >&2
  exit 1
fi

install -Dm644 "$root_dir/default/wayland-sessions/darklitearch.desktop" \
  /usr/share/wayland-sessions/darklitearch.desktop

if [[ -f "$root_dir/default/greetd/config.toml" ]]; then
  if [[ -f /etc/greetd/config.toml ]]; then
    cp -a /etc/greetd/config.toml /etc/greetd/config.toml.dla-backup
  fi
  install -Dm644 "$root_dir/default/greetd/config.toml" /etc/greetd/config.toml
fi

install -Dm644 "$root_dir/logo.svg" \
  /usr/share/icons/hicolor/scalable/apps/darklitearch.svg

for size in 16 24 32 48 64 128 256 512; do
  install -Dm644 "$root_dir/icons/${size}x${size}.png" \
    "/usr/share/icons/hicolor/${size}x${size}/apps/darklitearch.png"
done

install -Dm644 "$root_dir/logo.txt" /usr/share/darklitearch/logo.txt
install -Dm644 "$root_dir/icon.txt" /usr/share/darklitearch/icon.txt

"$root_dir/install/config/firefox.sh"

if command -v systemctl >/dev/null 2>&1; then
  systemctl enable greetd.service 2>/dev/null || true
fi
