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
    find bin scripts -type f -name '*.py' -print0 2>/dev/null
    while IFS= read -r -d '' candidate; do
      first_line="$(head -n 1 -- "$candidate" 2>/dev/null || true)"
      case "$first_line" in
        *python*) printf '%s\0' "$candidate" ;;
      esac
    done < <(find bin -type f -perm -u+x -print0 2>/dev/null)
  } | sort -zu
)

python3 -m py_compile "${python_files[@]}"

printf 'Validation passed: %d shell files, %d JSON files, %d Python files\n' \
  "${#shell_files[@]}" "${#json_files[@]}" "${#python_files[@]}"
