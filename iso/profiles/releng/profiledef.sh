#!/usr/bin/env bash
# shellcheck disable=SC2034

iso_name="darklitearch"
iso_label="DARKLITEARCH"
iso_publisher="DarkLiteArch <https://github.com/stylishlasher/darklitearch>"
iso_application="DarkLiteArch live desktop"
iso_version="0.1.0"
install_dir="darklitearch"
bootmodes=('bios.syslinux' 'uefi.systemd-boot')
pacman_conf="pacman.conf"
airootfs_image_type="squashfs"
airootfs_image_tool_options=('-comp' 'zstd' '-Xcompression-level' '19' '-b' '1M')
bootstrap_tarball_compression=('zstd' '-c' '-T0' '--auto-threads=logical' '--long' '-19')
kernel_params_x86_64="quiet loglevel=3 rd.systemd.show_status=1 console=tty0 console=ttyS0,115200"
file_permissions=(
  ["/etc/shadow"]="0:0:400"
  ["/root"]="0:0:750"
)
