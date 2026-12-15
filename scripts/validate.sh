#!/usr/bin/env bash
set -euo pipefail

root_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$root_dir"

mapfile -d '' shell_files < <(
  {
    find bin config default install scripts test -type f -name '*.sh' \
      -not -path '*/.git/*' -print0 2>/dev/null
    while IFS= read -r -d '' candidate; do
      first_line="$(head -n 1 -- "$candidate" 2>/dev/null || true)"
      case "$first_line" in
        *bash*|*/sh\ *) printf '%s\0' "$candidate" ;;
      esac
    done < <(find bin -type f -perm -u+x -print0 2>/dev/null)
  } | sort -zu
)

if command -v shellcheck >/dev/null 2>&1; then
  for file in "${shell_files[@]}"; do
    shellcheck --severity=warning "$file"
  done
else
  for file in "${shell_files[@]}"; do
    bash -n "$file"
  done
fi

mapfile -d '' json_files < <(
  find . -type f -name '*.json' \
    -not -path './.git/*' -not -path './out/*' -not -path './work/*' -print0 | sort -z
)

for file in "${json_files[@]}"; do
  if command -v jq >/dev/null 2>&1; then
    jq empty "$file"
  else
    python3 -m json.tool "$file" >/dev/null
  fi
done

mapfile -d '' python_files < <(
  {
    find bin scripts test -type f -name '*.py' -print0 2>/dev/null
    while IFS= read -r -d '' candidate; do
      first_line="$(head -n 1 -- "$candidate" 2>/dev/null || true)"
      case "$first_line" in
        *python*) printf '%s\0' "$candidate" ;;
      esac
    done < <(find bin -type f -perm -u+x -print0 2>/dev/null)
  } | sort -zu
)

python3 -m py_compile "${python_files[@]}"
python3 -m unittest discover -s test -p 'test_*.py'

expected_themes=(
  catppuccin-mocha
  dracula
  everforest
  gruvbox-dark
  kanagawa
  nord
  rose-pine
  tokyo-night
)
required_theme_files=(
  colors.json
  fastfetch.conf
  foot.ini
  fuzzel.conf
  mako.conf
  sway-theme.conf
  waybar.css
)
mapfile -t actual_themes < <(find themes -mindepth 1 -maxdepth 1 -type d -printf '%f\n' | sort)
[[ "${actual_themes[*]}" == "${expected_themes[*]}" ]] || {
  printf 'error: theme set differs from the eight required presets\n' >&2
  exit 1
}

for theme in "${expected_themes[@]}"; do
  theme_dir="themes/$theme"
  [[ -d "$theme_dir" ]] || {
    printf 'error: missing theme directory: %s\n' "$theme_dir" >&2
    exit 1
  }
  for theme_file in "${required_theme_files[@]}"; do
    [[ -s "$theme_dir/$theme_file" ]] || {
      printf 'error: missing theme file: %s/%s\n' "$theme_dir" "$theme_file" >&2
      exit 1
    }
  done
  python3 -m json.tool "$theme_dir/colors.json" >/dev/null
  python3 -m json.tool "$theme_dir/fastfetch.conf" >/dev/null
  if command -v foot >/dev/null 2>&1; then
    foot --config="$theme_dir/foot.ini" --check-config
  fi
  if command -v fuzzel >/dev/null 2>&1; then
    fuzzel --check-config --config "$theme_dir/fuzzel.conf"
  fi
done

python3 - <<'PY'
import json
from pathlib import Path

themes = Path("themes")
blurs = set()
opacities = set()
for palette_path in sorted(themes.glob("*/colors.json")):
    palette = json.loads(palette_path.read_text(encoding="utf-8"))
    blur = int(palette["blur"])
    opacity = float(palette["opacity"])
    if not 0 <= blur <= 10:
        raise SystemExit(f"error: invalid blur radius in {palette_path}: {blur}")
    if not 0.25 <= opacity <= 1.0:
        raise SystemExit(f"error: invalid opacity in {palette_path}: {opacity}")
    if blur in blurs:
        raise SystemExit(f"error: duplicate theme blur radius: {blur}")
    if opacity in opacities:
        raise SystemExit(f"error: duplicate theme opacity: {opacity}")
    blurs.add(blur)
    opacities.add(opacity)
PY

printf 'Validation passed: %d shell files, %d JSON files, %d Python files\n' \
  "${#shell_files[@]}" "${#json_files[@]}" "${#python_files[@]}"
