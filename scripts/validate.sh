#!/usr/bin/env bash
set -euo pipefail

root_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$root_dir"

mapfile -d '' shell_files < <(
  {
    find . -type f -name '*.sh' \
      -not -path './.git/*' -not -path './out/*' -not -path './work/*' \
      -print0 2>/dev/null
    while IFS= read -r -d '' candidate; do
      first_line="$(head -n 1 -- "$candidate" 2>/dev/null || true)"
      case "$first_line" in
        *bash*|*/sh\ *) printf '%s\0' "$candidate" ;;
      esac
    done < <(
      {
        find bin -type f -perm -u+x -print0 2>/dev/null
        find . -maxdepth 1 -type f -perm -u+x -print0 2>/dev/null
      }
    )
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

[[ -x bin/dla-backup && -x bin/dla-uninstall ]] || {
  printf 'error: backup and uninstall helpers must be executable\n' >&2
  exit 1
}
grep -q 'uninstall)' bin/dla || {
  printf 'error: bin/dla does not expose the uninstall command\n' >&2
  exit 1
}
if grep -Eq '^(base-devel|git)$' install/packages/dla-desktop.packages; then
  printf 'error: build-only packages must not be permanent desktop dependencies\n' >&2
  exit 1
fi
grep -q 'temporary_build_packages=(base-devel git)' install/packages.sh || {
  printf 'error: install/packages.sh does not manage temporary build dependencies\n' >&2
  exit 1
}

for iso_file in \
  Dockerfile \
  build-iso.sh \
  test-qemu.sh \
  iso/profiles/releng/profiledef.sh \
  iso/profiles/releng/pacman.conf \
  iso/profiles/releng/packages.x86_64 \
  iso/profiles/releng/bootstrap_packages \
  iso/profiles/releng/airootfs/root/customize_airootfs.sh \
  packaging/darklitearch-config/PKGBUILD; do
  [[ -s "$iso_file" ]] || {
    printf 'error: missing ISO build file: %s\n' "$iso_file" >&2
    exit 1
  }
done

[[ -x install.sh ]] || {
  printf 'error: the root quick installer must be executable\n' >&2
  exit 1
}
[[ -s .github/workflows/pages.yml ]] || {
  printf 'error: the GitHub Pages workflow is missing\n' >&2
  exit 1
}
for website_file in \
  website/darklitearch.html \
  website/logo.svg \
  docs/index.html \
  docs/logo.svg \
  docs/.nojekyll; do
  [[ -e "$website_file" ]] || {
    printf 'error: missing website file: %s\n' "$website_file" >&2
    exit 1
  }
done
python3 - <<'PY'
from pathlib import Path

for source, deployed in (
    (Path("website/darklitearch.html"), Path("docs/index.html")),
    (Path("website/logo.svg"), Path("docs/logo.svg")),
):
    if source.read_bytes() != deployed.read_bytes():
        raise SystemExit(f"error: deployed website file differs from source: {deployed}")
PY
grep -q 'actions/deploy-pages@' .github/workflows/pages.yml || {
  printf 'error: the Pages workflow does not deploy with actions/deploy-pages\n' >&2
  exit 1
}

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
from html.parser import HTMLParser
from pathlib import Path
from urllib.parse import unquote, urlsplit


class SiteParser(HTMLParser):
    def __init__(self) -> None:
        super().__init__()
        self.ids: set[str] = set()
        self.references: list[tuple[str, str]] = []

    def handle_starttag(self, tag: str, attrs: list[tuple[str, str | None]]) -> None:
        values = dict(attrs)
        if values.get("id"):
            self.ids.add(str(values["id"]))
        for attribute in ("href", "src"):
            value = values.get(attribute)
            if value:
                self.references.append((attribute, value))


site = Path("docs/index.html")
parser = SiteParser()
parser.feed(site.read_text(encoding="utf-8"))
manual_url = "https://github.com/stylishlasher/darklitearch/tree/main/manual"
if manual_url not in site.read_text(encoding="utf-8"):
    raise SystemExit("error: the website does not link to the repository manual")

for attribute, reference in parser.references:
    parts = urlsplit(reference)
    if parts.scheme or parts.netloc:
        continue
    if parts.path:
        target = (site.parent / unquote(parts.path)).resolve()
        if not target.exists():
            raise SystemExit(
                f"error: broken website {attribute} target in {site}: {reference}"
            )
    if parts.fragment and parts.fragment not in parser.ids:
        raise SystemExit(
            f"error: broken website anchor in {site}: {reference}"
        )
PY

python3 - <<'PY'
import re
from pathlib import Path

documentation = [Path("README.md"), *sorted(Path("manual").glob("*.md"))]
link_pattern = re.compile(r"\[[^\]]*\]\(([^)]+)\)")
for document in documentation:
    text = document.read_text(encoding="utf-8")
    for target in link_pattern.findall(text):
        target = target.strip().split()[0].strip("<>")
        if not target or target.startswith(("#", "http://", "https://", "mailto:")):
            continue
        path_text = target.split("#", 1)[0]
        if not path_text:
            continue
        resolved = (document.parent / path_text).resolve()
        if not resolved.exists():
            raise SystemExit(f"error: broken documentation link in {document}: {target}")
PY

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
