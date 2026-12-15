#!/usr/bin/env python3
"""Render a unified DarkLiteArch palette into every desktop component."""

from __future__ import annotations

import argparse
import json
from pathlib import Path
from typing import Any

DEFAULT_TERMINAL = {
    "black": "#313746",
    "red": "#f38ba8",
    "green": "#a6e3a1",
    "yellow": "#f9e2af",
    "blue": "#89b4fa",
    "magenta": "#f5c2e7",
    "cyan": "#94e2d5",
    "white": "#e8eaf0",
    "bright_black": "#6c7086",
    "bright_red": "#f38ba8",
    "bright_green": "#a6e3a1",
    "bright_yellow": "#f9e2af",
    "bright_blue": "#89b4fa",
    "bright_magenta": "#f5c2e7",
    "bright_cyan": "#94e2d5",
    "bright_white": "#ffffff",
}

LOGO = r"""$1 ____  _     _
$2|  _ \| |   | |
$1| | | | |   | |
$2| |_| | |___| |
$1|____/ \____/|_|"""


def parse_color(value: str) -> str:
    color = value.strip().lower()
    if not color.startswith("#"):
        color = f"#{color}"
    if len(color) == 4:
        color = "#" + "".join(part * 2 for part in color[1:])
    if len(color) not in (7, 9):
        raise ValueError(f"invalid color: {value}")
    int(color[1:], 16)
    return color


def color_at(data: dict[str, Any], name: str, default: str) -> str:
    colors = data.get("colors", {})
    entry = colors.get(name, {}) if isinstance(colors, dict) else {}
    if not entry and isinstance(colors, dict):
        dark = colors.get("dark", {})
        if isinstance(dark, dict):
            entry = dark.get(name, {})
    if isinstance(entry, dict):
        selected = entry.get("default", entry.get("dark", {}))
        if isinstance(selected, dict) and "color" in selected:
            return parse_color(selected["color"])
        if isinstance(selected, str):
            return parse_color(selected)
    elif isinstance(entry, str):
        return parse_color(entry)
    if name in data and isinstance(data[name], str):
        return parse_color(data[name])
    return parse_color(default)


def normalize_palette(data: dict[str, Any]) -> dict[str, Any]:
    if "colors" in data and isinstance(data["colors"], dict):
        palette = {
            "background": color_at(data, "background", "#111318"),
            "foreground": color_at(data, "on_surface", "#e8eaf0"),
            "muted": color_at(data, "on_surface_variant", "#8b93a7"),
            "accent": color_at(data, "primary", "#89b4fa"),
            "border": color_at(data, "outline_variant", "#313746"),
            "warning": color_at(data, "tertiary", "#f9e2af"),
            "critical": color_at(data, "error", "#f38ba8"),
            "surface": color_at(data, "surface_container", "#1e1f25"),
        }
    else:
        palette = {
            key: parse_color(str(data.get(key, default)))
            for key, default in {
                "background": "#111318",
                "foreground": "#e8eaf0",
                "muted": "#8b93a7",
                "accent": "#89b4fa",
                "border": "#313746",
                "warning": "#f9e2af",
                "critical": "#f38ba8",
                "surface": "#1e1f25",
            }.items()
        }

    terminal = data.get("terminal", {})
    if isinstance(terminal, dict):
        for name, default in DEFAULT_TERMINAL.items():
            palette.setdefault("terminal", {})[name] = parse_color(
                str(terminal.get(name, default))
            )
    else:
        palette["terminal"] = dict(DEFAULT_TERMINAL)

    palette["blur"] = max(0, min(10, int(data.get("blur", data.get("blur_radius", 5)))))
    palette["blur_passes"] = max(0, min(10, int(data.get("blur_passes", 3))))
    palette["opacity"] = max(0.25, min(1.0, float(data.get("opacity", 0.90))))
    return palette


def rgb(color: str) -> tuple[int, int, int]:
    value = color[-6:]
    return tuple(int(value[index : index + 2], 16) for index in (0, 2, 4))


def rgba(color: str, alpha: float) -> str:
    red, green, blue = rgb(color)
    return f"rgba({red}, {green}, {blue}, {alpha:.3f})"


def sway_color(color: str, opacity: float) -> str:
    red, green, blue = rgb(color)
    return f"#{red:02x}{green:02x}{blue:02x}{round(opacity * 255):02x}"


def fuzzel_color(color: str, opacity: float = 1.0) -> str:
    red, green, blue = rgb(color)
    return f"{red:02x}{green:02x}{blue:02x}{round(opacity * 255):02x}"


def write(path: Path, content: str) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(content, encoding="utf-8")


def render_sway(palette: dict[str, Any], path: Path) -> None:
    opacity = float(palette["opacity"])
    content = f"""set $theme_background {sway_color(palette['background'], opacity)}
set $theme_surface {sway_color(palette['surface'], opacity)}
set $theme_foreground {palette['foreground']}
set $theme_muted {palette['muted']}
set $theme_accent {palette['accent']}
set $theme_border {sway_color(palette['border'], opacity)}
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
    write(path, content)


def render_waybar(palette: dict[str, Any], path: Path) -> None:
    opacity = float(palette["opacity"])
    content = f"""* {{
  font-family: Inter, sans-serif;
  font-size: 13px;
  min-height: 0;
  border: none;
}}

#waybar {{
  background: {rgba(palette['background'], opacity)};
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
    write(path, content)


def render_fuzzel(palette: dict[str, Any], path: Path) -> None:
    opacity = float(palette["opacity"])
    content = f"""[main]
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
background={fuzzel_color(palette['background'], opacity)}
text={fuzzel_color(palette['foreground'])}
prompt={fuzzel_color(palette['accent'])}
placeholder={fuzzel_color(palette['muted'])}
input={fuzzel_color(palette['foreground'])}
match={fuzzel_color(palette['accent'])}
selection={fuzzel_color(palette['surface'])}
selection-text={fuzzel_color(palette['foreground'])}
selection-match={fuzzel_color(palette['accent'])}
counter={fuzzel_color(palette['muted'])}

[border]
width=1
radius=12
selection-radius=6
"""
    write(path, content)


def render_foot(palette: dict[str, Any], path: Path) -> None:
    terminal = palette["terminal"]
    opacity = float(palette["opacity"])

    def section(name: str) -> str:
        return f"""[colors-{name}]
alpha={opacity:.2f}
blur=yes
background={palette['background'][-6:]}
foreground={palette['foreground'][-6:]}
regular0={terminal['black'][-6:]}
regular1={terminal['red'][-6:]}
regular2={terminal['green'][-6:]}
regular3={terminal['yellow'][-6:]}
regular4={terminal['blue'][-6:]}
regular5={terminal['magenta'][-6:]}
regular6={terminal['cyan'][-6:]}
regular7={terminal['white'][-6:]}
bright0={terminal['bright_black'][-6:]}
bright1={terminal['bright_red'][-6:]}
bright2={terminal['bright_green'][-6:]}
bright3={terminal['bright_yellow'][-6:]}
bright4={terminal['bright_blue'][-6:]}
bright5={terminal['bright_magenta'][-6:]}
bright6={terminal['bright_cyan'][-6:]}
bright7={terminal['bright_white'][-6:]}
"""

    content = f"""[main]
font=monospace:size=12
dpi-aware=yes
initial-color-theme=dark
pad=8x8

[scrollback]
lines=10000

[cursor]
style=block
blink=no

{section('dark')}
{section('light')}
"""
    write(path, content)


def render_mako(palette: dict[str, Any], path: Path) -> None:
    opacity = float(palette["opacity"])
    content = f"""font=Inter 10
background-color={sway_color(palette['background'], opacity)}
text-color={palette['foreground']}
border-color={palette['accent']}
border-size=2
border-radius=8
padding=10x8
width=420
"""
    write(path, content)


def render_fastfetch(palette: dict[str, Any], config_path: Path, logo_path: Path) -> None:
    config = {
        "logo": {
            "type": "file",
            "source": str(logo_path),
            "color": {
                "1": palette["accent"],
                "2": palette["foreground"],
            },
            "padding": {"left": 2, "right": 2},
        },
        "modules": [
            {"type": "os", "key": "OS"},
            {"type": "host", "key": "Host"},
            {"type": "kernel", "key": "Kernel"},
            {"type": "uptime", "key": "Uptime"},
            {"type": "shell", "key": "Shell"},
            {"type": "wm", "key": "WM"},
            {"type": "custom", "key": "Theme", "format": str(palette.get("name", "DarkLiteArch"))},
            {"type": "cpu", "key": "CPU"},
            {"type": "memory", "key": "Memory"},
            {"type": "disk", "key": "Disk"},
            {"type": "terminal", "key": "Terminal"},
        ],
    }
    write(config_path, json.dumps(config, indent=2, ensure_ascii=False) + "\n")
    write(logo_path, LOGO + "\n")


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--palette", required=True, type=Path)
    parser.add_argument("--config-dir", required=True, type=Path)
    parser.add_argument("--theme-name", required=True)
    args = parser.parse_args()

    with args.palette.open(encoding="utf-8") as palette_file:
        palette = normalize_palette(json.load(palette_file))
    palette["name"] = args.theme_name

    config_dir = args.config_dir
    render_sway(palette, config_dir / "sway" / "theme.conf")
    render_waybar(palette, config_dir / "waybar" / "style.css")
    render_fuzzel(palette, config_dir / "fuzzel" / "fuzzel.conf")
    render_foot(palette, config_dir / "foot" / "foot.ini")
    render_mako(palette, config_dir / "mako" / "config")
    render_fastfetch(
        palette,
        config_dir / "fastfetch" / "config.jsonc",
        config_dir / "fastfetch" / "dla.logo",
    )

    state_dir = config_dir / "darklitearch"
    write(state_dir / "palette.json", json.dumps(palette, indent=2) + "\n")
    write(state_dir / "theme", args.theme_name + "\n")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
