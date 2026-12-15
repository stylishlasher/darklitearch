#!/usr/bin/env bash
set -euo pipefail

root_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
config_dir="${XDG_CONFIG_HOME:-$HOME/.config}"
backup_helper="$root_dir/bin/dla-backup"
backup_state="${DLA_BACKUP_STATE:-$HOME/.local/state/darklitearch/backups.json}"
backup_session="${DLA_USER_BACKUP_SESSION_ID:-$($backup_helper session --scope user)}"
export DLA_USER_BACKUP_SESSION_ID="$backup_session"
export DLA_BACKUP_STATE="$backup_state"

backup_destination() {
  "$backup_helper" record \
    --state-file "$backup_state" \
    --session-id "$backup_session" \
    --scope user \
    --destination "$1"
}

install_file() {
  local source_file="$1"
  local destination_file="$2"
  backup_destination "$destination_file"
  install -D -m 0644 -T "$source_file" "$destination_file"
}

install_file "$root_dir/config/sway/config" "$config_dir/sway/config"
install_file "$root_dir/config/sway/theme.conf" "$config_dir/sway/theme.conf"
install_file "$root_dir/config/waybar/config.json" "$config_dir/waybar/config.json"
install_file "$root_dir/config/waybar/config-minimal.json" "$config_dir/waybar/config-minimal.json"
install_file "$root_dir/config/waybar/config-extended.json" "$config_dir/waybar/config-extended.json"
install_file "$root_dir/config/waybar/style.css" "$config_dir/waybar/style.css"
install_file "$root_dir/config/fuzzel/fuzzel.conf" "$config_dir/fuzzel/fuzzel.conf"
install_file "$root_dir/config/foot/foot.ini" "$config_dir/foot/foot.ini"
install_file "$root_dir/config/mako/config" "$config_dir/mako/config"
install_file "$root_dir/config/swaylock/config" "$config_dir/swaylock/config"
install_file "$root_dir/config/swayidle/config" "$config_dir/swayidle/config"
install_file "$root_dir/config/xdg-terminal-exec/list" "$config_dir/xdg-terminal-exec/list"
install_file "$root_dir/config/environment.d/90-darklitearch.conf" \
  "$config_dir/environment.d/90-darklitearch.conf"

mkdir -p "$config_dir/sway/config.d"
mkdir -p "$HOME/.local/bin"
for command_path in "$root_dir"/bin/dla*; do
  [[ -f "$command_path" ]] || continue
  command_name="$(basename "$command_path")"
  command_destination="$HOME/.local/bin/$command_name"
  backup_destination "$command_destination"
  ln -Tsfn "$command_path" "$command_destination"
done

for generated_file in \
  "$config_dir/fastfetch/config.jsonc" \
  "$config_dir/fastfetch/dla.logo" \
  "$config_dir/darklitearch/palette.json" \
  "$config_dir/darklitearch/theme"; do
  backup_destination "$generated_file"
done

if [[ ! -f "$config_dir/darklitearch/theme" ]]; then
  "$root_dir/bin/dla-theme" set catppuccin-mocha
else
  "$root_dir/bin/dla-theme" reload
fi

if [[ "${DLA_SKIP_FIREFOX:-0}" != "1" ]]; then
  if [[ "${DLA_POLICY_INSTALLED:-0}" == "1" ]]; then
    DLA_SKIP_POLICY=1 "$root_dir/install/user/firefox.sh"
  else
    "$root_dir/install/user/firefox.sh"
  fi
fi

printf 'User configuration installed in %s\n' "$config_dir"
