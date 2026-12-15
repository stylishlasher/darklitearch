#!/usr/bin/env bash
set -euo pipefail

repository_url="${DLA_REPOSITORY_URL:-https://github.com/stylishlasher/darklitearch.git}"
repository_ref="${DLA_REPOSITORY_REF:-main}"

if [[ ${EUID:-$(id -u)} -eq 0 ]]; then
  printf 'error: run this installer as a regular user\n' >&2
  exit 1
fi

command -v git >/dev/null 2>&1 || {
  printf 'error: git is required to download DarkLiteArch\n' >&2
  exit 1
}

temporary_dir="$(mktemp -d "${TMPDIR:-/tmp}/darklitearch-install.XXXXXX")"
cleanup() {
  rm -rf -- "$temporary_dir"
}
trap cleanup EXIT

checkout_dir="$temporary_dir/repository"
printf 'Downloading DarkLiteArch from %s (%s)\n' "$repository_url" "$repository_ref"
for attempt in 1 2 3; do
  rm -rf -- "$checkout_dir"
  if git clone --depth 1 --branch "$repository_ref" \
    "$repository_url" "$checkout_dir"; then
    break
  fi
  if (( attempt == 3 )); then
    printf 'error: unable to clone the DarkLiteArch repository\n' >&2
    exit 1
  fi
  sleep 5
done

[[ -x "$checkout_dir/install/all.sh" ]] || {
  printf 'error: the cloned repository does not contain install/all.sh\n' >&2
  exit 1
}

printf 'Starting the DarkLiteArch installer\n'
"$checkout_dir/install/all.sh"
