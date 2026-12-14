# DarkLiteArch

DarkLiteArch is a lightweight Arch Linux desktop distribution created by
stylislasher and the DarkLiteArch project.

The distribution is designed around a fast, keyboard-driven workflow:

- SwayFX with rounded windows, shadows and subtle blur;
- Waybar and Fuzzel;
- Foot with a persistent server for immediate terminal startup;
- Firefox with privacy-focused enterprise policies;
- Bitwarden for password management;
- the `dla` command for installation, configuration and maintenance.

## Project layout

| Path | Purpose |
| --- | --- |
| `bin/` | User-facing `dla` commands |
| `config/` | Desktop and application configuration |
| `default/` | System-wide defaults installed by the distribution |
| `install/` | Installation and configuration scripts |
| `manual/` | User documentation |
| `scripts/` | Repository maintenance and validation tools |
| `themes/` | Color presets for the desktop stack |

## Branding

The source artwork is kept in `logo.svg`. Run `scripts/generate-icons.sh` to
regenerate the root icon and the PNG sizes in `icons/` with `rsvg-convert`.
No elevated privileges are required.

## License

DarkLiteArch is released under the [MIT License](LICENSE).
