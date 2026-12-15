#!/usr/bin/env bash
set -euo pipefail

root_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
policy_source="$root_dir/default/firefox/policies.json"
policy_destination="/usr/lib/firefox/distribution/policies.json"

if [[ ${EUID:-$(id -u)} -ne 0 ]]; then
  printf 'error: Firefox policy installation must run as root\n' >&2
  exit 1
fi

if [[ ! -f "$policy_source" ]]; then
  printf 'error: Firefox policy file not found: %s\n' "$policy_source" >&2
  exit 1
fi

install -Dm644 "$policy_source" "$policy_destination"
printf 'Installed Firefox policies at %s\n' "$policy_destination"
