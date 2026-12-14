# DarkLiteArch

DarkLiteArch is a lightweight Arch Linux desktop distribution created by
stylishlasher and the DarkLiteArch project.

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
