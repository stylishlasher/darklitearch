# Building and testing the live ISO

The repository contains a reproducible Docker and archiso build pipeline. It
builds the two AUR packages in an unprivileged builder, creates a local
pacman repository and produces the final image with `mkarchiso`.

## Requirements

The ISO builder needs:

- Docker with access to the daemon;
- outbound access to Arch Linux mirrors and the AUR;
- enough disk space for Docker layers, package caches and the final image;
- permission to run the final archiso container with elevated container
  privileges for loop devices and temporary mounts.

The QEMU test additionally needs `qemu-system-x86_64`, OVMF firmware and a
readable `/dev/kvm` device for hardware acceleration.

## Build the image

From the repository root:

```bash
./build-iso.sh
```

Useful options:

```bash
./build-iso.sh --no-cache
./build-iso.sh --tag darklitearch-iso-builder
```

The script writes these files to the repository root:

```text
darklitearch.iso
darklitearch.iso.sha256
```

The checksum file can be verified with:

```bash
sha256sum --check darklitearch.iso.sha256
```

Intermediate packages and the local repository are stored below `out/`.
These files are ignored by Git.

## Build stages

The `Dockerfile` separates the build into four responsibilities:

1. `aur-deps` installs official build dependencies.
2. `aur-builder` clones and builds `swayfx` and `swaylock-effects` as the
   unprivileged `builder` user.
3. `local-package-builder` builds the `darklitearch-config` package.
4. `local-repo` creates a signed-off local repository database for pacman.
5. `iso-tools` installs `archiso` and runs the final image build.

`scripts/build-iso-container.sh` copies the profile and local repository into
an isolated archiso work directory, runs `mkarchiso`, and writes the stable
`darklitearch.iso` name plus its SHA-256 checksum.

## Test prerequisites

Check the local QEMU environment without starting a virtual machine:

```bash
./test-qemu.sh --check
```

The checker verifies the ISO, OVMF firmware and KVM access. OVMF paths can be
overridden when firmware is installed elsewhere:

```bash
OVMF_CODE=/path/to/OVMF_CODE.4m.fd \
OVMF_VARS=/path/to/OVMF_VARS.4m.fd \
./test-qemu.sh --check
```

## Start the virtual machine

```bash
./test-qemu.sh
```

The launcher uses:

- OVMF for UEFI;
- 4 GiB of RAM;
- two virtual CPUs by default;
- KVM acceleration when available;
- a virtio GPU with VirGL;
- user-mode networking;
- the ISO attached as a CD-ROM.

For a software-only run on a host without `/dev/kvm`:

```bash
DLA_QEMU_ACCEL=tcg ./test-qemu.sh
```

The serial log is written to
`/tmp/opencode/darklitearch-qemu-serial.log`.

## Live login

At the greetd prompt, use the live account:

```text
Username: darklite
Password: darklite
```

The live image contains the desktop configuration, themes, Firefox, Bitwarden
and the `dla` command. Changes made in the live session do not modify the ISO
or the host.
