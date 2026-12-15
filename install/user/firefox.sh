#!/usr/bin/env bash
set -euo pipefail

profile_name="webapp"
policy_destination="/usr/lib/firefox/distribution/policies.json"

script_path="${BASH_SOURCE[0]}"
while [[ -L "$script_path" ]]; do
  link_target="$(readlink "$script_path")"
  if [[ "$link_target" = /* ]]; then
    script_path="$link_target"
  else
    script_path="$(cd "$(dirname "$script_path")" && pwd)/$link_target"
  fi
done

repo_root="$(cd "$(dirname "$script_path")/../.." && pwd)"
profile_template="$repo_root/default/firefox/profile/webapp"
policy_source="$repo_root/default/firefox/policies.json"
backup_helper="$repo_root/bin/dla-backup"
backup_state="${DLA_BACKUP_STATE:-$HOME/.local/state/darklitearch/backups.json}"
backup_user_session="${DLA_USER_BACKUP_SESSION_ID:-$($backup_helper session --scope user)}"
export DLA_USER_BACKUP_SESSION_ID="$backup_user_session"

profiles_ini=""
profile_root=""
profile_section=""
profile_path_value=""
profile_relative=""
profile_default=""
resolved_profile_path=""
lock_directory=""
profile_created_by_dla=false
created_profile_path=""
expected_profile_path="${DLA_EXPECTED_PROFILE_PATH:-}"
state_dir="${XDG_STATE_HOME:-$HOME/.local/state}/darklitearch"
profile_manifest="$state_dir/firefox.json"

usage() {
  cat <<'EOF'
Usage: firefox.sh [install|list|remove]

Commands:
  install  Create or update the webapp profile and install Firefox policies
  list     Print the path of the webapp profile
  remove   Safely remove the webapp profile
EOF
}

die() {
  printf 'error: %s\n' "$*" >&2
  exit 1
}

backup_user_destination() {
  local destination="$1"
  shift
  if [[ "${DLA_SKIP_BACKUP:-0}" == "1" ]]; then
    return
  fi
  "$backup_helper" record \
    --state-file "$backup_state" \
    --session-id "$backup_user_session" \
    --scope user \
    --destination "$destination" \
    "$@"
}

[[ -n "${HOME:-}" ]] || die "HOME must be set"

cleanup() {
  if [[ -n "$lock_directory" && -d "$lock_directory" ]]; then
    rmdir -- "$lock_directory" 2>/dev/null || true
  fi
}
trap cleanup EXIT

acquire_profile_lock() {
  local lock_base="${XDG_RUNTIME_DIR:-}"
  if [[ "$lock_base" != /* || ! -d "$lock_base" || ! -w "$lock_base" ]]; then
    lock_base="$HOME/.cache"
    mkdir -p -- "$lock_base" 2>/dev/null || true
    chmod 700 -- "$lock_base" 2>/dev/null || true
  fi

  lock_directory="$lock_base/dla-firefox-profile-${UID}.lock"
  if ! mkdir -- "$lock_directory" 2>/dev/null; then
    die "another Firefox profile operation is in progress"
  fi
}

profile_ini_candidates() {
  local xdg_config_home="${XDG_CONFIG_HOME:-$HOME/.config}"
  if [[ "$xdg_config_home" != /* ]]; then
    xdg_config_home="$HOME/.config"
  fi

  printf '%s\n' \
    "$HOME/.mozilla/firefox/profiles.ini" \
    "$xdg_config_home/mozilla/firefox/profiles.ini"
}

backup_profile_registries() {
  local candidate
  while IFS= read -r candidate; do
    backup_user_destination "$candidate" --preserve-if-missing
  done < <(profile_ini_candidates)
}

active_profiles_ini() {
  local candidate
  while IFS= read -r candidate; do
    if [[ -f "$candidate" ]]; then
      printf '%s\n' "$candidate"
      return
    fi
  done < <(profile_ini_candidates)
  return 1
}

# Return five records: match count, section, Path, IsRelative, and Default.
named_profile_fields() {
  if [[ -z "$profiles_ini" || ! -f "$profiles_ini" ]]; then
    printf '0\n-\n-\n1\n0\n'
    return
  fi

  awk -v target="$profile_name" '
    function trim(value) {
      sub(/^[ \t]+/, "", value)
      sub(/[ \t]+$/, "", value)
      return value
    }

    function unquote(value) {
      if (value ~ /^".*"$/) {
        value = substr(value, 2, length(value) - 2)
      } else if (value ~ /^\047.*\047$/) {
        value = substr(value, 2, length(value) - 2)
      }
      return value
    }

    function flush_section() {
      if (!have_section) {
        return
      }
      if (have_name && name == target) {
        match_count++
        if (match_count == 1) {
          matched_section = section_header
          matched_path = path
          matched_relative = relative
          matched_default = is_default
        }
      }
    }

    {
      sub(/\r$/, "")
    }

    /^[ \t]*\[[^]]+\][ \t]*$/ {
      flush_section()
      have_section = 1
      section_header = $0
      have_name = 0
      name = ""
      path = ""
      relative = "1"
      is_default = "0"
      next
    }

    {
      line = $0
      if (line ~ /^[ \t]*Name[ \t]*=/) {
        value = line
        sub(/^[^=]*=/, "", value)
        name = unquote(trim(value))
        have_name = 1
      } else if (line ~ /^[ \t]*Path[ \t]*=/) {
        value = line
        sub(/^[^=]*=/, "", value)
        path = unquote(trim(value))
      } else if (line ~ /^[ \t]*IsRelative[ \t]*=/) {
        value = line
        sub(/^[^=]*=/, "", value)
        value = unquote(trim(value))
        relative = (value == "0") ? "0" : "1"
      } else if (line ~ /^[ \t]*Default[ \t]*=/) {
        value = line
        sub(/^[^=]*=/, "", value)
        value = unquote(trim(value))
        is_default = (value == "1") ? "1" : "0"
      }
    }

    END {
      flush_section()
      print match_count + 0
      print (matched_section == "" ? "-" : matched_section)
      print (matched_path == "" ? "-" : matched_path)
      print (matched_relative == "" ? "1" : matched_relative)
      print (matched_default == "" ? "0" : matched_default)
    }
  ' "$profiles_ini"
}

find_profile() {
  local -a fields
  local match_count

  if ! profiles_ini="$(active_profiles_ini)"; then
    profiles_ini=""
    profile_root=""
  else
    profile_root="$(dirname "$profiles_ini")"
  fi

  mapfile -t fields <<<"$(named_profile_fields)"
  match_count="${fields[0]:-0}"

  if [[ "$match_count" -gt 1 ]]; then
    printf 'error: multiple Firefox profiles are named %s\n' "$profile_name" >&2
    return 2
  fi
  if [[ "$match_count" != "1" ]]; then
    return 1
  fi

  profile_section="${fields[1]:--}"
  profile_path_value="${fields[2]:--}"
  profile_relative="${fields[3]:-1}"
  profile_default="${fields[4]:-0}"

  if [[ "$profile_section" == "-" || "$profile_path_value" == "-" ]]; then
    die "Firefox profile '$profile_name' has no valid Path"
  fi
}

resolve_profile_path() {
  local path="$profile_path_value"

  if [[ "$profile_relative" == "0" ]]; then
    [[ "$path" == /* ]] || die "absolute Firefox profile path is invalid"
  elif [[ "$path" != /* ]]; then
    path="$profile_root/$path"
  fi

  command -v realpath >/dev/null 2>&1 || die "realpath is required"
  resolved_profile_path="$(realpath -m -- "$path")"
}

create_profile() {
  local profile_log
  local attempt
  local status

  profile_created_by_dla=false
  if find_profile; then
    resolve_profile_path
    [[ -d "$resolved_profile_path" ]] || \
      die "Firefox profile '$profile_name' is registered but its directory is missing"
    created_profile_path="$resolved_profile_path"
    return
  else
    status=$?
    [[ "$status" -eq 1 ]] || die "could not locate the Firefox profile registry"
  fi

  command -v firefox >/dev/null 2>&1 || die "Firefox is required"
  profile_log="$(mktemp "${TMPDIR:-/tmp}/darklitearch-firefox-profile.XXXXXX")"

  if ! firefox --no-remote -CreateProfile webapp >"$profile_log" 2>&1; then
    printf '%s\n' "$(<"$profile_log")" >&2
    rm -f -- "$profile_log"
    die "Firefox could not create the '$profile_name' profile"
  fi

  for ((attempt = 1; attempt <= 100; attempt++)); do
    if find_profile; then
      resolve_profile_path
      if [[ -d "$resolved_profile_path" ]]; then
        profile_created_by_dla=true
        rm -f -- "$profile_log"
        created_profile_path="$resolved_profile_path"
        return
      fi
    else
      status=$?
      [[ "$status" -eq 1 ]] || break
    fi
    sleep 0.1
  done

  printf '%s\n' "$(<"$profile_log")" >&2
  rm -f -- "$profile_log"
  die "Firefox did not register the '$profile_name' profile in time"
}

install_profile_files() {
  local profile_path="$1"

  [[ -r "$profile_template/user.js" ]] || \
    die "Firefox profile template is missing: $profile_template/user.js"
  [[ -r "$profile_template/chrome/userChrome.css" ]] || \
    die "Firefox profile template is missing: $profile_template/chrome/userChrome.css"

  if [[ -e "$profile_path/parent.lock" || -e "$profile_path/.parentlock" || \
    -e "$profile_path/lock" ]]; then
    die "the Firefox webapp profile is in use; close Firefox first"
  fi

  backup_user_destination "$profile_path/user.js"
  backup_user_destination "$profile_path/chrome/userChrome.css"

  install -D -m 0644 -T "$profile_template/user.js" "$profile_path/user.js"
  install -D -m 0644 -T "$profile_template/chrome/userChrome.css" \
    "$profile_path/chrome/userChrome.css"
}

install_system_policies() {
  [[ -r "$policy_source" ]] || die "Firefox policy file not found: $policy_source"

  local system_installer="$repo_root/install/config/firefox.sh"
  if [[ "${EUID:-$(id -u)}" -eq 0 ]]; then
    "$system_installer"
  else
    command -v sudo >/dev/null 2>&1 || die "sudo is required to install Firefox policies"
    sudo "$system_installer"
  fi
}

write_profile_manifest() {
  local profile_path="$1"
  local created="$2"

  install -d -m 700 "$state_dir"
  python3 - "$profile_manifest" "$profile_path" "$created" <<'PY'
import datetime as dt
import json
import os
import pathlib
import sys
import tempfile

path = pathlib.Path(sys.argv[1])
data = {
    "version": 1,
    "profile_name": "webapp",
    "profile_path": str(pathlib.Path(sys.argv[2]).resolve()),
    "created_by_darklitearch": sys.argv[3] == "true",
    "updated_at": dt.datetime.now(dt.timezone.utc).isoformat(timespec="seconds"),
}
descriptor, temporary_name = tempfile.mkstemp(prefix=f".{path.name}.", dir=path.parent)
try:
    with os.fdopen(descriptor, "w", encoding="utf-8") as output:
        json.dump(data, output, indent=2)
        output.write("\n")
    os.chmod(temporary_name, 0o600)
    os.replace(temporary_name, path)
finally:
    try:
        os.unlink(temporary_name)
    except FileNotFoundError:
        pass
PY
}

install_webapp_profile() {
  local profile_path

  acquire_profile_lock
  backup_profile_registries
  create_profile
  profile_path="$created_profile_path"
  install_profile_files "$profile_path"
  write_profile_manifest "$profile_path" "$profile_created_by_dla"
  printf 'Firefox webapp profile: %s\n' "$profile_path"
}

list_webapp_profile() {
  local status

  if find_profile; then
    resolve_profile_path
    printf '%s\n' "$resolved_profile_path"
  else
    status=$?
    if [[ "$status" -eq 1 ]]; then
      printf 'Firefox webapp profile is not installed.\n'
      return
    fi
    die "could not locate the Firefox profile registry"
  fi
}

remove_profile_entry() {
  local temporary_file

  temporary_file="$(mktemp "$profile_root/.profiles.ini.XXXXXX")"
  awk -v target="$profile_section" '
    {
      sub(/\r$/, "")
    }
    $0 == target {
      skipping = 1
      next
    }
    /^[ \t]*\[[^]]+\][ \t]*$/ {
      skipping = 0
    }
    !skipping {
      print
    }
  ' "$profiles_ini" >"$temporary_file"

  chmod --reference="$profiles_ini" "$temporary_file"
  mv -f -- "$temporary_file" "$profiles_ini"
}

remove_empty_profile_registry() {
  if [[ -f "$profiles_ini" ]] && \
    ! grep -Eq '^[[:space:]]*\[[^]]+\][[:space:]]*$' "$profiles_ini"; then
    rm -f -- "$profiles_ini"
  fi
}

remove_webapp_profile() {
  local status
  local profile_dir
  local profile_real
  local profile_root_real
  local expected_real
  local current_real

  if find_profile; then
    :
  else
    status=$?
    if [[ "$status" -eq 1 ]]; then
      printf 'Firefox webapp profile is not installed.\n'
      return
    fi
    die "could not locate the Firefox profile registry"
  fi

  acquire_profile_lock
  resolve_profile_path
  profile_dir="$resolved_profile_path"

  if [[ -n "$expected_profile_path" ]]; then
    command -v realpath >/dev/null 2>&1 || die "realpath is required for safe profile removal"
    expected_real="$(realpath -m -- "$expected_profile_path")"
    current_real="$(realpath -m -- "$profile_dir")"
    [[ "$current_real" == "$expected_real" ]] || \
      die "the registered webapp profile no longer matches the managed profile"
  fi

  [[ "$profile_default" != "1" ]] || die "refusing to remove the default Firefox profile"
  if grep -Fqx "Default=$profile_path_value" "$profiles_ini" || \
    grep -Fqx "Default=$profile_dir" "$profiles_ini"; then
    die "refusing to remove the default Firefox profile"
  fi

  if [[ -d "$profile_dir" ]]; then
    [[ ! -L "$profile_dir" ]] || die "refusing to remove a symlinked Firefox profile"
    if [[ -e "$profile_dir/parent.lock" || -e "$profile_dir/.parentlock" || \
      -e "$profile_dir/lock" ]]; then
      die "the Firefox webapp profile is in use; close Firefox first"
    fi

    command -v realpath >/dev/null 2>&1 || die "realpath is required for safe profile removal"
    profile_root_real="$(realpath -e -- "$profile_root")"
    profile_real="$(realpath -e -- "$profile_dir")"
    case "$profile_real" in
      "$profile_root_real"/*) ;;
      *) die "refusing to remove a Firefox profile outside $profile_root" ;;
    esac

    backup_user_destination "$profiles_ini"
    remove_profile_entry
    rm -rf --one-file-system -- "$profile_real"
    remove_empty_profile_registry
    printf 'Removed Firefox webapp profile: %s\n' "$profile_real"
  else
    backup_user_destination "$profiles_ini"
    remove_profile_entry
    remove_empty_profile_registry
    printf 'Removed Firefox webapp profile registration: %s\n' "$profile_dir"
  fi
}

command_name="${1:-install}"
if [[ $# -gt 1 ]]; then
  usage >&2
  exit 2
fi

case "$command_name" in
  install)
    install_webapp_profile
    if [[ "${DLA_SKIP_POLICY:-0}" != "1" ]]; then
      install_system_policies
      printf 'Installed Firefox policies at %s\n' "$policy_destination"
    fi
    ;;
  list)
    list_webapp_profile
    ;;
  remove)
    remove_webapp_profile
    ;;
  -h|--help|help)
    usage
    ;;
  *)
    printf 'error: unknown command: %s\n\n' "$command_name" >&2
    usage >&2
    exit 2
    ;;
esac
