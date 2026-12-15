#!/usr/bin/env bash
set -euo pipefail

root_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
config_dir="${XDG_CONFIG_HOME:-$HOME/.config}"

install_file() {
  local source_file="$1"
  local destination_file="$2"
  install -Dm644 "$source_file" "$destination_file"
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
  ln -sfn "$command_path" "$HOME/.local/bin/$(basename "$command_path")"
done

if [[ ! -f "$config_dir/darklitearch/theme" ]]; then
  "$root_dir/bin/dla-theme" set catppuccin-mocha
else
  "$root_dir/bin/dla-theme" reload
fi

"$root_dir/install/user/firefox.sh"

printf 'User configuration installed in %s\n' "$config_dir"
