# DarkLiteArch

DarkLiteArch is a lightweight Arch Linux desktop distribution created by
stylishlasher. It combines a fast, keyboard-driven SwayFX session with a
unified theme system, a privacy-focused Firefox profile and reproducible live
ISO builds.

## Highlights

- SwayFX with rounded windows, shadows and configurable blur;
- Waybar status bar with minimal and extended presets;
- Fuzzel launcher with application search, calculator, DuckDuckGo search,
  command mode, clipboard history and emoji picker;
- Foot terminal with a persistent server and live palette updates;
- eight coordinated themes plus wallpaper-generated Matugen palettes;
- Firefox policies, an isolated `webapp` profile, Bitwarden and Yazi;
- transparent Python/Rich control center;
- timestamped configuration backups and `dla uninstall` rollback;
- Docker and archiso pipeline for `darklitearch.iso`;
- OVMF/QEMU test launcher with 4 GiB RAM, KVM and VirGL.

## Quick start on Arch Linux

Download or clone this repository, then run:

```bash
./dla install
```

The installer installs official packages, builds `yay-bin`, installs the
SwayFX AUR packages, creates the greetd user and applies the user and system
configuration. Build tools are installed temporarily and removed when they
were not already present.

Log out after installation and select the DarkLiteArch session at greetd.

Detailed instructions are in the [installation guide](manual/installation.md).

## Use the ISO

Build the live image with Docker:

```bash
./build-iso.sh
```

The script creates `darklitearch.iso` and `darklitearch.iso.sha256` in the
repository root. Test it with:

```bash
./test-qemu.sh --check
./test-qemu.sh
```

See the [live ISO guide](manual/iso.md) for build stages, live credentials and
software-emulation fallback.

## Command overview

| Command | Purpose |
| --- | --- |
| `dla install` | Install the desktop and user configuration |
| `dla uninstall` | Restore backups and remove managed files |
| `dla refresh` | Reload the theme and desktop components |
| `dla launch` | Open the smart Fuzzel launcher |
| `dla theme ...` | Manage themes, wallpaper palettes and blur |
| `dla gui` | Open the transparent control center |
| `dla webapp URL` | Open a URL in the isolated Firefox profile |
| `dla doctor` | Check required desktop components |
| `dla sway\|waybar\|fuzzel\|mako ...` | Manage and validate components |

Run `dla help` for the complete command list.

## Documentation

The [manual index](manual/README.md) covers:

- [installation on Arch Linux](manual/installation.md);
- [ISO build and QEMU testing](manual/iso.md);
- [keyboard shortcuts](manual/keyboard-shortcuts.md);
- [themes and Matugen](manual/themes.md);
- [the smart launcher](manual/launcher.md);
- [the `dla gui` control center](manual/control-center.md);
- [Firefox and web applications](manual/firefox.md);
- [backups and uninstall](manual/backup-uninstall.md);
- [troubleshooting](manual/troubleshooting.md).

## Validation and CI

Run all local checks with:

```bash
./scripts/validate.sh
```

The validator checks shell syntax and ShellCheck findings, JSON and Python
syntax, unit tests, the eight-theme set, unique blur and opacity values,
native Foot and Fuzzel configurations when those tools are installed, backup
and rollback behavior, and required ISO build files.

GitHub Actions runs the same validator on pushes and pull requests targeting
`main`.

## Project layout

| Path | Purpose |
| --- | --- |
| `bin/` | User-facing `dla` commands |
| `config/` | Desktop and application configuration |
| `default/` | System-wide defaults installed by the distribution |
| `install/` | Installation and configuration scripts |
| `iso/` | Current archiso releng profile |
| `manual/` | Full user documentation |
| `packaging/` | Local `darklitearch-config` package |
| `scripts/` | Repository maintenance and validation tools |
| `test/` | Unit and regression tests |
| `themes/` | Coordinated color presets for the desktop stack |
| `Dockerfile` | Multi-stage AUR, local repository and ISO builder |
| `build-iso.sh` | Root Docker ISO build entry point |
| `test-qemu.sh` | OVMF, KVM and VirGL test launcher |

## Branding

The source artwork is kept in `logo.svg`. Run `scripts/generate-icons.sh` to
regenerate the root icon and the PNG sizes in `icons/` with
`/usr/bin/rsvg-convert`. No elevated privileges are required.

## Acknowledgments and inherited code

Parts inherited from the Omarchy project remain copyright-protected as
follows:

> Copyright (c) David Heinemeier Hansson

Those inherited parts are distributed under the MIT License:

> Permission is hereby granted, free of charge, to any person obtaining
> a copy of this software and associated documentation files (the
> "Software"), to deal in the Software without restriction, including
> without limitation the rights to use, copy, modify, merge, publish,
> distribute, sublicense, and/or sell copies of the Software, and to
> permit persons to whom the Software is furnished to do so, subject to
> the following conditions:
>
> The above copyright notice and this permission notice shall be
> included in all copies or substantial portions of the Software.
>
> THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND,
> EXPRESS OR IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF
> MERCHANTABILITY, FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT.
> IN NO EVENT SHALL THE AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY
> CLAIM, DAMAGES OR OTHER LIABILITY, WHETHER IN AN ACTION OF CONTRACT,
> TORT OR OTHERWISE, ARISING FROM, OUT OF OR IN CONNECTION WITH THE
> SOFTWARE OR THE USE OR OTHER DEALINGS IN THE SOFTWARE.

## License

Copyright (c) 2026 stylishlasher. DarkLiteArch is released under the
[GNU Affero General Public License v3.0 or later](LICENSE).
