#!/usr/bin/env bash
set -euo pipefail

root_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
iso_path="$root_dir/darklitearch.iso"
ovmf_code="${OVMF_CODE:-/usr/share/edk2/x64/OVMF_CODE.4m.fd}"
ovmf_vars="${OVMF_VARS:-/usr/share/edk2/x64/OVMF_VARS.4m.fd}"
memory_mb=4096
cpus="${DLA_QEMU_CPUS:-2}"
display="${DLA_QEMU_DISPLAY:-gtk}"
serial="${DLA_QEMU_SERIAL:-file:/tmp/opencode/darklitearch-qemu-serial.log}"
monitor="${DLA_QEMU_MONITOR:-}"
acceleration="${DLA_QEMU_ACCEL:-kvm}"
gpu_mode="${DLA_QEMU_GPU:-virgl}"
check_only=0

usage() {
  cat <<'EOF'
Usage: test-qemu.sh [darklitearch.iso] [options]

Options:
  --check          Verify all prerequisites without starting QEMU
  -h, --help       Show this help

The VM uses OVMF, 4 GiB RAM, KVM acceleration and a VirGL virtio GPU.
Set DLA_QEMU_ACCEL=tcg for software CPU emulation.
EOF
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    --check)
      check_only=1
      ;;
    -h|--help)
      usage
      exit 0
      ;;
    --*)
      printf 'error: unknown option: %s\n' "$1" >&2
      usage >&2
      exit 2
      ;;
    *)
      iso_path="$1"
      ;;
  esac
  shift
done

fail() {
  printf 'error: %s\n' "$*" >&2
  exit 1
}

command -v qemu-system-x86_64 >/dev/null 2>&1 || \
  fail 'qemu-system-x86_64 is required'
[[ -f "$iso_path" ]] || fail "ISO not found: $iso_path"
[[ -f "$ovmf_code" ]] || fail "OVMF firmware not found: $ovmf_code"
[[ -f "$ovmf_vars" ]] || fail "OVMF variable store not found: $ovmf_vars"
if [[ "$acceleration" == "kvm" ]]; then
  [[ -r /dev/kvm && -w /dev/kvm ]] || \
    fail '/dev/kvm is unavailable; enable KVM or set DLA_QEMU_ACCEL=tcg'
fi

qemu_device_help="$(qemu-system-x86_64 -device help 2>/dev/null || true)"
qemu_display_help="$(qemu-system-x86_64 -display help 2>/dev/null || true)"
gpu_description='software virtio GPU'
gpu_args=(-vga virtio)

if [[ "$gpu_mode" == "virgl" ]]; then
  if grep -q 'virtio-vga-gl' <<<"$qemu_device_help"; then
    gpu_description='virtio-vga-gl with VirGL'
    gpu_args=(-vga none -device virtio-vga-gl)
  elif grep -q 'virtio-gpu-pci' <<<"$qemu_device_help"; then
    virgl_properties="$(qemu-system-x86_64 -device virtio-gpu-pci,help 2>/dev/null || true)"
    grep -q 'virgl' <<<"$virgl_properties" || \
      fail 'this QEMU build does not expose the virtio-gpu-pci VirGL property'
    gpu_description='virtio-gpu-pci with VirGL'
    gpu_args=(-vga none -device "virtio-gpu-pci,virgl=on")
  else
    fail 'this QEMU build does not provide a VirGL-capable virtio display device'
  fi
elif [[ "$gpu_mode" != "software" ]]; then
  fail 'DLA_QEMU_GPU must be virgl or software'
fi

case "$display" in
  gtk|sdl)
    grep -q "^${display}" <<<"$qemu_display_help" || \
      fail "QEMU display backend not found: $display"
    display="$display,gl=on"
    ;;
  egl-headless)
    grep -q '^egl-headless' <<<"$qemu_display_help" || \
      fail 'QEMU display backend not found: egl-headless'
    display='egl-headless,gl=on'
    ;;
  none)
    ;;
  *)
    fail "unsupported QEMU display backend: $display"
    ;;
esac

if (( check_only )); then
  printf 'QEMU prerequisites are satisfied:\n'
  printf '  ISO:    %s\n' "$iso_path"
  printf '  OVMF:   %s\n' "$ovmf_code"
  printf '  RAM:    %d MiB\n' "$memory_mb"
  printf '  Accel:  %s\n' "$acceleration"
  printf '  GPU:    %s\n' "$gpu_description"
  printf '  Display: %s\n' "$display"
  exit 0
fi

state_dir="${TMPDIR:-/tmp}/opencode"
install -d -m 0755 "$state_dir"
variables_copy="$state_dir/darklitearch-ovmf-vars-$$.fd"
cp "$ovmf_vars" "$variables_copy"
cleanup() {
  rm -f "$variables_copy"
}
trap cleanup EXIT

if [[ "$acceleration" == "kvm" ]]; then
  cpu_model='host'
else
  cpu_model='max'
fi

qemu_args=(
  -name darklitearch
  -machine q35
  -accel "$acceleration"
  -cpu "$cpu_model"
  -m "$memory_mb"
  -smp "$cpus"
  -drive "if=pflash,format=raw,readonly=on,file=$ovmf_code"
  -drive "if=pflash,format=raw,file=$variables_copy"
  -drive "file=$iso_path,media=cdrom,readonly=on"
  "${gpu_args[@]}"
  -device qemu-xhci
  -netdev "user,id=network0"
  -device "virtio-net-pci,netdev=network0"
  -display "$display"
  -serial "$serial"
  -no-reboot
)
if [[ -n "$monitor" ]]; then
  qemu_args+=(-monitor "unix:$monitor,server=on,wait=off")
fi

printf 'Starting DarkLiteArch with OVMF, %d MiB RAM, %s and %s\n' \
  "$memory_mb" "$acceleration" "$gpu_description"
qemu-system-x86_64 "${qemu_args[@]}"
