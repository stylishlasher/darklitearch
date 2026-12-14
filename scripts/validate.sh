#!/usr/bin/env bash
set -euo pipefail

root_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$root_dir"

mapfile -d '' shell_files < <(
  find bin config default install scripts test -type f \( -name '*.sh' -o -path 'bin/*' \) \
    -not -path '*/.git/*' -print0 2>/dev/null | sort -z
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

printf 'Validation passed: %d shell files, %d JSON files\n' \
  "${#shell_files[@]}" "${#json_files[@]}"
