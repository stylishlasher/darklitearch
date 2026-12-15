#!/usr/bin/env bash
set -euo pipefail

root_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
backup_helper="$root_dir/bin/dla-backup"
backup_state="/var/lib/darklitearch/backups.json"
backup_session="${DLA_BACKUP_SESSION_ID:-$($backup_helper session --scope system)}"
export DLA_BACKUP_SESSION_ID="$backup_session"

backup_destination() {
  "$backup_helper" record \
    --state-file "$backup_state" \
    --session-id "$backup_session" \
    --scope system \
    --destination "$1"
}

if [[ ${EUID:-$(id -u)} -ne 0 ]]; then
  printf 'error: system configuration must run as root\n' >&2
  exit 1
fi

backup_destination /usr/share/wayland-sessions/darklitearch.desktop
install -D -m 0644 -T "$root_dir/default/wayland-sessions/darklitearch.desktop" \
  /usr/share/wayland-sessions/darklitearch.desktop

if [[ -f "$root_dir/default/greetd/config.toml" ]]; then
  backup_destination /etc/greetd/config.toml
  install -D -m 0644 -T "$root_dir/default/greetd/config.toml" /etc/greetd/config.toml
fi

backup_destination /usr/share/icons/hicolor/scalable/apps/darklitearch.svg
install -D -m 0644 -T "$root_dir/logo.svg" \
  /usr/share/icons/hicolor/scalable/apps/darklitearch.svg

for size in 16 24 32 48 64 128 256 512; do
  icon_destination="/usr/share/icons/hicolor/${size}x${size}/apps/darklitearch.png"
  backup_destination "$icon_destination"
  install -D -m 0644 -T "$root_dir/icons/${size}x${size}.png" "$icon_destination"
done

backup_destination /usr/share/darklitearch/logo.txt
backup_destination /usr/share/darklitearch/icon.txt
install -D -m 0644 -T "$root_dir/logo.txt" /usr/share/darklitearch/logo.txt
install -D -m 0644 -T "$root_dir/icon.txt" /usr/share/darklitearch/icon.txt

"$root_dir/install/config/firefox.sh"

if ! id greeter >/dev/null 2>&1; then
  useradd --system --create-home --home-dir /var/lib/greeter \
    --shell /bin/bash greeter
fi
for group_name in input video render; do
  if getent group "$group_name" >/dev/null; then
    usermod --append --groups "$group_name" greeter
  fi
done

if command -v systemctl >/dev/null 2>&1; then
  systemctl enable greetd.service 2>/dev/null || true
  systemctl enable NetworkManager.service 2>/dev/null || true
  systemctl enable bluetooth.service 2>/dev/null || true
fi
