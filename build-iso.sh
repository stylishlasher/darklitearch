#!/usr/bin/env bash
set -euo pipefail

root_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
output_dir="${DLA_ISO_OUTPUT_DIR:-$root_dir/out}"
image_tag="${DLA_ISO_IMAGE_TAG:-darklitearch-iso-builder}"
no_cache=0
container_name="darklitearch-iso-build-$$"
local_repo_container="darklitearch-local-repo-$$"

usage() {
  cat <<'EOF'
Usage: build-iso.sh [options]

Options:
  --no-cache       Rebuild every Docker stage without using cached layers
  --tag TAG        Docker image tag for the ISO tools (default: darklitearch-iso-builder)
  -h, --help       Show this help

The resulting darklitearch.iso is written to the repository root.
EOF
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    --no-cache)
      no_cache=1
      ;;
    --tag)
      shift
      [[ $# -gt 0 ]] || {
        printf 'error: --tag requires a value\n' >&2
        exit 2
      }
      image_tag="$1"
      ;;
    -h|--help)
      usage
      exit 0
      ;;
    *)
      printf 'error: unknown option: %s\n' "$1" >&2
      usage >&2
      exit 2
      ;;
  esac
  shift
done

command -v docker >/dev/null 2>&1 || {
  printf 'error: docker is required to build the ISO\n' >&2
  exit 1
}
docker info >/dev/null 2>&1 || {
  printf 'error: the Docker daemon is not available\n' >&2
  exit 1
}

install -d -m 0755 "$output_dir"
build_args=(--target local-repo --tag "$image_tag-local-repo" --file "$root_dir/Dockerfile")
if (( no_cache )); then
  build_args+=(--no-cache)
fi

cleanup() {
  docker rm -f "$container_name" >/dev/null 2>&1 || true
  docker rm -f "$local_repo_container" >/dev/null 2>&1 || true
}
trap cleanup EXIT

printf 'Building the local package repository (official packages + unprivileged AUR builder)\n'
docker build "${build_args[@]}" "$root_dir"
docker create --name "$local_repo_container" "$image_tag-local-repo" >/dev/null
rm -rf "$output_dir/dla-local-repo"
docker cp "$local_repo_container:/out/dla-local-repo" "$output_dir/dla-local-repo"
docker rm "$local_repo_container" >/dev/null

printf 'Preparing the privileged archiso tools image\n'
tools_args=(--target iso-tools --tag "$image_tag" --file "$root_dir/Dockerfile")
if (( no_cache )); then
  tools_args+=(--no-cache)
fi
docker build "${tools_args[@]}" "$root_dir"

printf 'Building darklitearch.iso with mkarchiso\n'
docker run --rm \
  --privileged \
  --name "$container_name" \
  --volume "$root_dir:/build:ro" \
  --volume "$output_dir:/out" \
  --volume "$output_dir/dla-local-repo:/input-repo:ro" \
  "$image_tag" \
  /usr/local/bin/build-iso-container

rm -f "$root_dir/darklitearch.iso" "$root_dir/darklitearch.iso.sha256"
cp "$output_dir/darklitearch.iso" "$root_dir/darklitearch.iso"
cp "$output_dir/darklitearch.iso.sha256" "$root_dir/darklitearch.iso.sha256"
(
  cd "$root_dir"
  sha256sum darklitearch.iso > darklitearch.iso.sha256
)

printf '\nBuilt ISO:\n'
ls -lh "$root_dir/darklitearch.iso"
cat "$root_dir/darklitearch.iso.sha256"
