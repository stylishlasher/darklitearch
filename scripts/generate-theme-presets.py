#!/usr/bin/env python3
"""Generate the bundled DarkLiteArch theme presets.

The generated files are checked in so every preset is self-contained and can be
inspected without running the renderer.  Run this script after changing a
palette definition.
"""

from __future__ import annotations

import json
from pathlib import Path
from typing import Any

ROOT = Path(__file__).resolve().parent.parent
THEMES = ROOT / "themes"

PALETTES: dict[str, dict[str, Any]] = {
    "catppuccin-mocha": {
        "name": "Catppuccin Mocha",
        "background": "#1e1e2e",
        "foreground": "#cdd6f4",
        "muted": "#a6adc8",
        "accent": "#cba6f7",
        "border": "#45475a",
        "warning": "#f9e2af",
        "critical": "#f38ba8",
        "surface": "#313244",
        "terminal": {
            "black": "#45475a", "red": "#f38ba8", "green": "#a6e3a1",
            "yellow": "#f9e2af", "blue": "#89b4fa", "magenta": "#f5c2e7",
            "cyan": "#94e2d5", "white": "#bac2de", "bright_black": "#585b70",
            "bright_red": "#f38ba8", "bright_green": "#a6e3a1",
            "bright_yellow": "#f9e2af", "bright_blue": "#89b4fa",
            "bright_magenta": "#f5c2e7", "bright_cyan": "#94e2d5",
            "bright_white": "#ffffff",
        },
        "blur": 6,
        "blur_passes": 3,
        "opacity": 0.88,
    },
    "gruvbox-dark": {
        "name": "Gruvbox Dark",
        "background": "#282828",
        "foreground": "#ebdbb2",
        "muted": "#a89984",
        "accent": "#fabd2f",
        "border": "#504945",
        "warning": "#b8bb26",
        "critical": "#fb4934",
        "surface": "#3c3836",
        "terminal": {
            "black": "#504945", "red": "#fb4934", "green": "#b8bb26",
            "yellow": "#fabd2f", "blue": "#83a598", "magenta": "#d3869b",
            "cyan": "#8ec07c", "white": "#ebdbb2", "bright_black": "#928374",
            "bright_red": "#fb4934", "bright_green": "#b8bb26",
            "bright_yellow": "#fabd2f", "bright_blue": "#83a598",
            "bright_magenta": "#d3869b", "bright_cyan": "#8ec07c",
            "bright_white": "#ffffff",
        },
        "blur": 4,
        "blur_passes": 2,
        "opacity": 0.92,
    },
    "nord": {
        "name": "Nord",
        "background": "#2e3440",
        "foreground": "#eceff4",
        "muted": "#d8dee9",
        "accent": "#88c0d0",
        "border": "#4c566a",
        "warning": "#ebcb8b",
        "critical": "#bf616a",
        "surface": "#3b4252",
        "terminal": {
            "black": "#3b4252", "red": "#bf616a", "green": "#a3be8c",
            "yellow": "#ebcb8b", "blue": "#81a1c1", "magenta": "#b48ead",
            "cyan": "#88c0d0", "white": "#e5e9f0", "bright_black": "#4c566a",
            "bright_red": "#bf616a", "bright_green": "#a3be8c",
            "bright_yellow": "#ebcb8b", "bright_blue": "#81a1c1",
            "bright_magenta": "#b48ead", "bright_cyan": "#8fbcbb",
            "bright_white": "#eceff4",
        },
        "blur": 8,
        "blur_passes": 3,
        "opacity": 0.90,
    },
    "rose-pine": {
        "name": "Rosé Pine",
        "background": "#191724",
        "foreground": "#e0def4",
        "muted": "#908caa",
        "accent": "#c4a7e7",
        "border": "#403d52",
        "warning": "#f6c177",
        "critical": "#eb6f92",
        "surface": "#1f1d2e",
        "terminal": {
            "black": "#26233a", "red": "#eb6f92", "green": "#9ccfd8",
            "yellow": "#f6c177", "blue": "#31748f", "magenta": "#c4a7e7",
            "cyan": "#ebbcba", "white": "#e0def4", "bright_black": "#6e6a86",
            "bright_red": "#eb6f92", "bright_green": "#9ccfd8",
            "bright_yellow": "#f6c177", "bright_blue": "#31748f",
            "bright_magenta": "#c4a7e7", "bright_cyan": "#ebbcba",
            "bright_white": "#ffffff",
        },
        "blur": 7,
        "blur_passes": 3,
        "opacity": 0.89,
    },
    "kanagawa": {
        "name": "Kanagawa",
        "background": "#1f1f28",
        "foreground": "#dcd7ba",
        "muted": "#a6a69c",
        "accent": "#7e9cd8",
        "border": "#363646",
        "warning": "#e6c384",
        "critical": "#e82424",
        "surface": "#2a2a37",
        "terminal": {
            "black": "#090618", "red": "#e82424", "green": "#98bb6c",
            "yellow": "#e6c384", "blue": "#7e9cd8", "magenta": "#957fb8",
            "cyan": "#7aa89f", "white": "#c8c093", "bright_black": "#727169",
            "bright_red": "#e82424", "bright_green": "#98bb6c",
            "bright_yellow": "#e6c384", "bright_blue": "#7e9cd8",
            "bright_magenta": "#957fb8", "bright_cyan": "#7aa89f",
            "bright_white": "#dcd7ba",
        },
        "blur": 5,
        "blur_passes": 3,
        "opacity": 0.91,
    },
    "tokyo-night": {
        "name": "Tokyo Night",
        "background": "#1a1b26",
        "foreground": "#c0caf5",
        "muted": "#9aa5ce",
        "accent": "#7aa2f7",
        "border": "#414868",
        "warning": "#e0af68",
        "critical": "#f7768e",
        "surface": "#24283b",
        "terminal": {
            "black": "#15161e", "red": "#f7768e", "green": "#9ece6a",
            "yellow": "#e0af68", "blue": "#7aa2f7", "magenta": "#bb9af7",
            "cyan": "#7dcfff", "white": "#a9b1d6", "bright_black": "#414868",
            "bright_red": "#f7768e", "bright_green": "#9ece6a",
            "bright_yellow": "#e0af68", "bright_blue": "#7aa2f7",
            "bright_magenta": "#bb9af7", "bright_cyan": "#7dcfff",
            "bright_white": "#c0caf5",
        },
        "blur": 7,
        "blur_passes": 4,
        "opacity": 0.87,
    },
    "everforest": {
        "name": "Everforest",
        "background": "#2d353b",
        "foreground": "#d3c6aa",
        "muted": "#9da9a0",
        "accent": "#a7c080",
        "border": "#53635d",
        "warning": "#dbbc7f",
        "critical": "#e67e80",
        "surface": "#343f44",
        "terminal": {
            "black": "#343f44", "red": "#e67e80", "green": "#a7c080",
            "yellow": "#dbbc7f", "blue": "#7fbbb3", "magenta": "#d699b6",
            "cyan": "#83c092", "white": "#d3c6aa", "bright_black": "#859289",
            "bright_red": "#e67e80", "bright_green": "#a7c080",
            "bright_yellow": "#dbbc7f", "bright_blue": "#7fbbb3",
            "bright_magenta": "#d699b6", "bright_cyan": "#83c092",
            "bright_white": "#ffffff",
        },
        "blur": 6,
        "blur_passes": 3,
        "opacity": 0.90,
    },
    "dracula": {
        "name": "Dracula",
        "background": "#282a36",
        "foreground": "#f8f8f2",
        "muted": "#b8b8b2",
        "accent": "#bd93f9",
        "border": "#44475a",
        "warning": "#f1fa8c",
        "critical": "#ff5555",
        "surface": "#343746",
        "terminal": {
            "black": "#21222c", "red": "#ff5555", "green": "#50fa7b",
            "yellow": "#f1fa8c", "blue": "#bd93f9", "magenta": "#ff79c6",
            "cyan": "#8be9fd", "white": "#f8f8f2", "bright_black": "#6272a4",
            "bright_red": "#ff5555", "bright_green": "#50fa7b",
            "bright_yellow": "#f1fa8c", "bright_blue": "#bd93f9",
            "bright_magenta": "#ff79c6", "bright_cyan": "#8be9fd",
            "bright_white": "#ffffff",
        },
        "blur": 6,
        "blur_passes": 3,
        "opacity": 0.88,
    },
}

LOGO = r"""$1 ____  _     _
$2|  _ \| |   | |
$1| | | | |   | |
$2| |_| | |___| |
$1|____/ \____/|_|"""


def rgb(color: str) -> tuple[int, int, int]:
    value = color.removeprefix("#")
    return tuple(int(value[index:index + 2], 16) for index in (0, 2, 4))


def rgba(color: str, alpha: float) -> str:
    red, green, blue = rgb(color)
    return f"rgba({red}, {green}, {blue}, {alpha:.3f})"


def hex8(color: str, alpha: float = 1.0) -> str:
    return color.removeprefix("#") + f"{round(alpha * 255):02x}"


def sway_hex(color: str, alpha: float) -> str:
    red, green, blue = rgb(color)
    return f"#{red:02x}{green:02x}{blue:02x}{round(alpha * 255):02x}"


def write(path: Path, content: str) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(content, encoding="utf-8")


def render_foot(palette: dict[str, Any]) -> str:
    terminal = palette["terminal"]
    lines = [
        "[main]",
        "font=monospace:size=12",
        "dpi-aware=yes",
        "pad=8x8",
        "",
        "[scrollback]",
        "lines=10000",
        "",
        "[cursor]",
        "style=block",
        "blink=no",
        "",
        "[colors-dark]",
        f"alpha={palette['opacity']:.2f}",
        "alpha-mode=matching",
        "blur=yes",
        f"background={palette['background'].removeprefix('#')}",
        f"foreground={palette['foreground'].removeprefix('#')}",
    ]
    for index in range(8):
        lines.append(f"regular{index}={terminal[f'{'black red green yellow blue magenta cyan white'.split()[index]}'].removeprefix('#')}")
    for index in range(8):
        lines.append(f"bright{index}={terminal[f'{'bright_black bright_red bright_green bright_yellow bright_blue bright_magenta bright_cyan bright_white'.split()[index]}'].removeprefix('#')}")
    return "\n".join(lines) + "\n"


def render_fuzzel(palette: dict[str, Any]) -> str:
    opacity = palette["opacity"]
    return f"""[main]
font=Inter:size=13
dpi-aware=auto
lines=12
width=38
horizontal-pad=24
vertical-pad=10
inner-pad=4
prompt="> "
placeholder=Search applications, ?web, >command or expression
match-mode=fzf
auto-select=no
terminal=foot {{cmd}}
exit-on-keyboard-focus-loss=no

[colors]
background={hex8(palette['background'], opacity)}
text={hex8(palette['foreground'])}
prompt={hex8(palette['accent'])}
placeholder={hex8(palette['muted'])}
input={hex8(palette['foreground'])}
match={hex8(palette['accent'])}
selection={hex8(palette['surface'])}
selection-text={hex8(palette['foreground'])}
selection-match={hex8(palette['accent'])}
counter={hex8(palette['muted'])}

[border]
width=1
radius=12
selection-radius=6
"""


def render_waybar(palette: dict[str, Any]) -> str:
    return f"""* {{
  font-family: Inter, sans-serif;
  font-size: 13px;
  min-height: 0;
  border: none;
}}

#waybar {{
  background: {rgba(palette['background'], palette['opacity'])};
  color: {palette['foreground']};
  border-bottom: 1px solid {rgba(palette['border'], 0.9)};
}}

#workspaces button {{
  padding: 0 8px;
  color: {palette['muted']};
  border-bottom: 2px solid transparent;
  border-radius: 6px;
}}

#workspaces button.focused {{
  color: {palette['foreground']};
  background: {rgba(palette['accent'], 0.22)};
  border-bottom-color: {palette['accent']};
}}

#window {{ color: {palette['foreground']}; }}

#cpu, #memory, #backlight, #network, #pulseaudio, #bluetooth {{
  color: {palette['muted']};
  padding: 0 4px;
}}

#battery.warning {{ color: {palette['warning']}; }}
#battery.critical {{ color: {palette['critical']}; }}
#clock, #custom-launcher {{ color: {palette['foreground']}; padding: 0 8px; }}
"""


def render_sway(palette: dict[str, Any]) -> str:
    opacity = palette["opacity"]
    return f"""set $theme_background {sway_hex(palette['background'], opacity)}
set $theme_surface {sway_hex(palette['surface'], opacity)}
set $theme_foreground {palette['foreground']}
set $theme_muted {palette['muted']}
set $theme_accent {palette['accent']}
set $theme_border {sway_hex(palette['border'], opacity)}
set $theme_warning {palette['warning']}
set $theme_critical {palette['critical']}

client.focused $theme_accent $theme_background $theme_foreground $theme_accent
client.focused_inactive $theme_border $theme_background $theme_foreground $theme_border
client.unfocused $theme_border $theme_background $theme_muted $theme_border
client.urgent $theme_critical $theme_background $theme_foreground $theme_critical

blur enable
blur_passes {palette['blur_passes']}
blur_radius {palette['blur']}
blur_noise 0.02
default_dim_inactive {max(0.15, 1.0 - opacity):.2f}

layer_effects "waybar" {{
  blur enable;
  shadows enable;
  corner_radius 12;
}}

layer_effects "launcher" {{
  blur enable;
  shadows enable;
  corner_radius 12;
}}

layer_effects "mako" {{
  blur enable;
  shadows enable;
  corner_radius 8;
}}
"""


def render_mako(palette: dict[str, Any]) -> str:
    return f"""font=Inter 10
background-color={sway_hex(palette['background'], palette['opacity'])}
text-color={palette['foreground']}
border-color={palette['accent']}
border-size=2
border-radius=8
padding=10x8
width=420
"""


def render_fastfetch(palette: dict[str, Any]) -> str:
    config = {
        "logo": {
            "type": "file",
            "source": "~/.config/fastfetch/dla.logo",
            "color": {"1": palette["accent"], "2": palette["foreground"]},
            "padding": {"left": 2, "right": 2},
        },
        "modules": [
            {"type": "os", "key": "OS"},
            {"type": "host", "key": "Host"},
            {"type": "kernel", "key": "Kernel"},
            {"type": "uptime", "key": "Uptime"},
            {"type": "shell", "key": "Shell"},
            {"type": "wm", "key": "WM"},
            {"type": "custom", "key": "Theme", "format": palette["name"]},
            {"type": "cpu", "key": "CPU"},
            {"type": "memory", "key": "Memory"},
            {"type": "disk", "key": "Disk"},
            {"type": "terminal", "key": "Terminal"},
        ],
    }
    return json.dumps(config, indent=2, ensure_ascii=False) + "\n"


def main() -> int:
    for theme_name, palette in PALETTES.items():
        theme_dir = THEMES / theme_name
        write(theme_dir / "colors.json", json.dumps(palette, indent=2) + "\n")
        write(theme_dir / "foot.ini", render_foot(palette))
        write(theme_dir / "fuzzel.conf", render_fuzzel(palette))
        write(theme_dir / "waybar.css", render_waybar(palette))
        write(theme_dir / "sway-theme.conf", render_sway(palette))
        write(theme_dir / "mako.conf", render_mako(palette))
        write(theme_dir / "fastfetch.conf", render_fastfetch(palette))
        write(theme_dir / "dla.logo", LOGO + "\n")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
