#!/usr/bin/env bash
set -euo pipefail

root_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
profile_name="webapp"
profile_root="${HOME:?HOME must be set}/.mozilla/firefox"
profiles_ini="$profile_root/profiles.ini"
profiles_dir="$profile_root/Profiles"
profile_template="$root_dir/default/firefox/profile/webapp"
policy_source="$root_dir/default/firefox/policies.json"
policy_destination="/usr/lib/firefox/distribution/policies.json"

lock_directory=""
temporary_file=""

usage() {
  cat <<'EOF'
Usage: firefox.sh [install|list|remove]

  install  Create or update the webapp profile and install Firefox policies
  list     Print the path of the webapp profile
  remove   Safely remove the webapp profile
EOF
}

die() {
  printf 'error: %s\n' "$*" >&2
  exit 1
}

cleanup() {
  if [[ -n "$temporary_file" && -e "$temporary_file" ]]; then
    rm -f -- "$temporary_file"
  fi
  if [[ -n "$lock_directory" && -d "$lock_directory" ]]; then
    rmdir -- "$lock_directory" 2>/dev/null || true
  fi
}
trap cleanup EXIT

acquire_profile_lock() {
  mkdir -p -- "$profile_root"
  lock_directory="$profile_root/.dla-firefox-profile.lock"
  if ! mkdir -- "$lock_directory" 2>/dev/null; then
    die "another Firefox profile operation is in progress"
  fi
}

# Return four records: match count, path, IsRelative, and Default.
named_profile_fields() {
  if [[ ! -f "$profiles_ini" ]]; then
    printf '0\n-\n1\n0\n'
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
        value = unquote(trim(value))
        name = value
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
      print (matched_path == "" ? "-" : matched_path)
      print (matched_relative == "" ? "1" : matched_relative)
      print (matched_default == "" ? "0" : matched_default)
    }
  ' "$profiles_ini"
}

resolve_profile_path() {
  local relative="$1"
  local configured_path="$2"

  if [[ "$relative" == "0" ]]; then
    [[ "$configured_path" == /* ]] || die "absolute Firefox profile path is invalid"
    printf '%s\n' "$configured_path"
  elif [[ "$configured_path" == /* ]]; then
    printf '%s\n' "$configured_path"
  else
    printf '%s/%s\n' "$profile_root" "$configured_path"
  fi
}

append_profile_entry() {
  local configured_path="$1"
  local profile_number=0

  while grep -Fqx -- "[Profile$profile_number]" "$profiles_ini"; do
    ((profile_number += 1))
  done

  temporary_file="$(mktemp "$profile_root/.profiles.ini.XXXXXX")"
  if [[ -f "$profiles_ini" ]]; then
    cat -- "$profiles_ini" >"$temporary_file"
  fi
  chmod 600 "$temporary_file"
  printf '\n[Profile%s]\nName=%s\nIsRelative=1\nPath=%s\n' \
    "$profile_number" "$profile_name" "$configured_path" >>"$temporary_file"
  mv -f -- "$temporary_file" "$profiles_ini"
  temporary_file=""
}

remove_profile_entry() {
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
      if (!(have_name && name == target)) {
        printf "%s", section_buffer
      }
    }

    {
      sub(/\r$/, "")
    }

    /^[ \t]*\[[^]]+\][ \t]*$/ {
      flush_section()
      have_section = 1
      have_name = 0
      name = ""
      section_buffer = $0 ORS
      next
    }

    {
      if (!have_section) {
        print
        next
      }

      line = $0
      if (line ~ /^[ \t]*Name[ \t]*=/) {
        value = line
        sub(/^[^=]*=/, "", value)
        value = unquote(trim(value))
        name = value
        have_name = 1
      }
      section_buffer = section_buffer line ORS
    }

    END {
      flush_section()
    }
  ' "$profiles_ini" >"$temporary_file"
  chmod 600 "$temporary_file"
  mv -f -- "$temporary_file" "$profiles_ini"
  temporary_file=""
}

install_profile_files() {
  local profile_dir="$1"

  [[ -r "$profile_template/user.js" ]] || die "Firefox profile template is missing: $profile_template"
  [[ -r "$profile_template/chrome/userChrome.css" ]] || \
    die "Firefox profile template is missing: $profile_template/chrome/userChrome.css"

  mkdir -p -- "$profile_dir/chrome"
  install -Dm644 "$profile_template/user.js" "$profile_dir/user.js"
  install -Dm644 "$profile_template/chrome/userChrome.css" \
    "$profile_dir/chrome/userChrome.css"
}

install_system_policies() {
  [[ -r "$policy_source" ]] || die "Firefox policy file not found: $policy_source"

  if [[ ${EUID:-$(id -u)} -eq 0 ]]; then
    install -Dm644 "$policy_source" "$policy_destination"
  else
    command -v sudo >/dev/null 2>&1 || die "sudo is required to install Firefox policies"
    sudo -- install -Dm644 "$policy_source" "$policy_destination"
  fi
}

install_webapp_profile() {
  [[ ${EUID:-$(id -u)} -ne 0 ]] || die "run this installer as a regular user"

  acquire_profile_lock
  mkdir -p -- "$profiles_dir"

  local profile_data
  local -a profile_fields
  profile_data="$(named_profile_fields)"
  mapfile -t profile_fields <<<"$profile_data"

  local match_count="${profile_fields[0]:-0}"
  local profile_dir=""

  if [[ "$match_count" -gt 1 ]]; then
    die "multiple Firefox profiles are named '$profile_name'"
  fi

  if [[ "$match_count" == "1" ]]; then
    local configured_path="${profile_fields[1]:-}"
    local relative="${profile_fields[2]:-1}"
    [[ "$configured_path" != "-" && -n "$configured_path" ]] || \
      die "Firefox profile '$profile_name' has no valid Path"
    profile_dir="$(resolve_profile_path "$relative" "$configured_path")"
    mkdir -p -- "$profile_dir"
  else
    profile_dir="$(mktemp -d "$profiles_dir/webapp.XXXXXX")"
    local relative_path="Profiles/$(basename -- "$profile_dir")"
    append_profile_entry "$relative_path"
  fi

  install_profile_files "$profile_dir"
  printf 'Firefox webapp profile: %s\n' "$profile_dir"
}

list_webapp_profile() {
  local profile_data
  local -a profile_fields
  profile_data="$(named_profile_fields)"
  mapfile -t profile_fields <<<"$profile_data"

  local match_count="${profile_fields[0]:-0}"
  if [[ "$match_count" == "0" ]]; then
    printf 'Firefox webapp profile is not installed.\n'
    return
  fi
  if [[ "$match_count" -gt 1 ]]; then
    die "multiple Firefox profiles are named '$profile_name'"
  fi

  local configured_path="${profile_fields[1]:-}"
  local relative="${profile_fields[2]:-1}"
  [[ "$configured_path" != "-" && -n "$configured_path" ]] || \
    die "Firefox profile '$profile_name' has no valid Path"
  resolve_profile_path "$relative" "$configured_path"
}

remove_webapp_profile() {
  [[ ${EUID:-$(id -u)} -ne 0 ]] || die "run this operation as a regular user"
  [[ -f "$profiles_ini" ]] || die "Firefox webapp profile is not installed"

  acquire_profile_lock

  local profile_data
  local -a profile_fields
  profile_data="$(named_profile_fields)"
  mapfile -t profile_fields <<<"$profile_data"

  local match_count="${profile_fields[0]:-0}"
  if [[ "$match_count" == "0" ]]; then
    printf 'Firefox webapp profile is not installed.\n'
    return
  fi
  if [[ "$match_count" -gt 1 ]]; then
    die "multiple Firefox profiles are named '$profile_name'"
  fi

  local configured_path="${profile_fields[1]:-}"
  local relative="${profile_fields[2]:-1}"
  local is_default="${profile_fields[3]:-0}"
  [[ "$configured_path" != "-" && -n "$configured_path" ]] || \
    die "Firefox profile '$profile_name' has no valid Path"
  [[ "$is_default" != "1" ]] || die "refusing to remove the default Firefox profile"

  local profile_dir
  profile_dir="$(resolve_profile_path "$relative" "$configured_path")"

  if [[ -d "$profile_dir" ]]; then
    [[ ! -L "$profile_dir" ]] || die "refusing to remove a symlinked Firefox profile"
    if [[ -e "$profile_dir/.parentlock" || -e "$profile_dir/lock" ]]; then
      die "the Firefox webapp profile is in use; close Firefox first"
    fi

    command -v realpath >/dev/null 2>&1 || die "realpath is required for safe profile removal"
    local profiles_root_real
    local profile_real
    profiles_root_real="$(realpath -e -- "$profiles_dir")"
    profile_real="$(realpath -e -- "$profile_dir")"
    case "$profile_real" in
      "$profiles_root_real"/*) ;;
      *) die "refusing to remove a Firefox profile outside $profiles_dir" ;;
    esac

    cp -p -- "$profiles_ini" "$profiles_ini.dla-backup"
    temporary_file="$(mktemp "$profile_root/.profiles.ini.XXXXXX")"
    remove_profile_entry
    rm -rf --one-file-system -- "$profile_real"
    printf 'Removed Firefox webapp profile: %s\n' "$profile_real"
  else
    cp -p -- "$profiles_ini" "$profiles_ini.dla-backup"
    temporary_file="$(mktemp "$profile_root/.profiles.ini.XXXXXX")"
    remove_profile_entry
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
    install_system_policies
    printf 'Installed Firefox policies at %s\n' "$policy_destination"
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
