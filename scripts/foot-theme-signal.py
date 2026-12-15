#!/usr/bin/env python3
"""Apply a palette to running Foot terminals through standard OSC sequences.

Foot supports the URxvt rgba background extension, so OSC 11 can update both
the background color and its opacity without terminating existing sessions.
"""

from __future__ import annotations

import argparse
import json
import os
from pathlib import Path
from typing import Any

ST = "\x1b\\"


def rgb(color: str) -> tuple[int, int, int]:
    value = color.removeprefix("#")[-6:]
    return tuple(int(value[index:index + 2], 16) for index in (0, 2, 4))


def rgb_spec(color: str) -> str:
    red, green, blue = rgb(color)
    return f"rgb:{red:02x}/{green:02x}/{blue:02x}"


def rgba_spec(color: str, opacity: float) -> str:
    red, green, blue = rgb(color)
    alpha = max(0, min(255, round(opacity * 255)))
    return f"rgba:{red:02x}/{green:02x}/{blue:02x}/{alpha:02x}"


def terminal_palette(data: dict[str, Any]) -> dict[str, str]:
    defaults = {
        "black": "#313746", "red": "#f38ba8", "green": "#a6e3a1",
        "yellow": "#f9e2af", "blue": "#89b4fa", "magenta": "#f5c2e7",
        "cyan": "#94e2d5", "white": "#e8eaf0",
        "bright_black": "#6c7086", "bright_red": "#f38ba8",
        "bright_green": "#a6e3a1", "bright_yellow": "#f9e2af",
        "bright_blue": "#89b4fa", "bright_magenta": "#f5c2e7",
        "bright_cyan": "#94e2d5", "bright_white": "#ffffff",
    }
    configured = data.get("terminal", {})
    if not isinstance(configured, dict):
        configured = {}
    return {name: str(configured.get(name, default)) for name, default in defaults.items()}


def build_sequences(data: dict[str, Any]) -> bytes:
    foreground = str(data.get("foreground", "#e8eaf0"))
    background = str(data.get("background", "#111318"))
    surface = str(data.get("surface", "#1e1f25"))
    muted = str(data.get("muted", "#8b93a7"))
    opacity = max(0.25, min(1.0, float(data.get("opacity", 0.90))))

    sequences = [
        f"\x1b]10;{rgb_spec(foreground)}{ST}",
        f"\x1b]11;{rgba_spec(background, opacity)}{ST}",
        f"\x1b]12;{rgb_spec(foreground)}{ST}",
        f"\x1b]17;{rgb_spec(surface)}{ST}",
        f"\x1b]19;{rgb_spec(muted)}{ST}",
    ]

    palette = terminal_palette(data)
    names = [
        "black", "red", "green", "yellow", "blue", "magenta", "cyan", "white",
        "bright_black", "bright_red", "bright_green", "bright_yellow",
        "bright_blue", "bright_magenta", "bright_cyan", "bright_white",
    ]
    for index, name in enumerate(names):
        sequences.append(f"\x1b]4;{index};{rgb_spec(palette[name])}{ST}")

    return "".join(sequences).encode("ascii")


def foot_pts() -> set[str]:
    terminals: set[str] = set()
    proc = Path("/proc")

    for process_dir in proc.iterdir():
        if not process_dir.name.isdigit():
            continue
        try:
            comm = (process_dir / "comm").read_text(encoding="utf-8").strip()
        except (FileNotFoundError, PermissionError, ProcessLookupError):
            continue
        if comm not in {"foot", "footclient"}:
            continue

        fd_dir = process_dir / "fd"
        try:
            descriptors = list(fd_dir.iterdir())
        except (FileNotFoundError, PermissionError, ProcessLookupError):
            continue
        for descriptor in descriptors:
            try:
                target = os.readlink(descriptor)
            except (FileNotFoundError, PermissionError, ProcessLookupError):
                continue
            if target.startswith("/dev/pts/") and target[8:].isdigit():
                terminals.add(target)

    return terminals


def apply_to_running_foot(sequence: bytes) -> int:
    updated = 0
    for terminal in sorted(foot_pts()):
        try:
            descriptor = os.open(terminal, os.O_WRONLY | os.O_NOCTTY | os.O_NONBLOCK)
        except OSError:
            continue
        try:
            os.write(descriptor, sequence)
            updated += 1
        except OSError:
            pass
        finally:
            os.close(descriptor)
    return updated


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--palette", required=True, type=Path)
    args = parser.parse_args()

    with args.palette.open(encoding="utf-8") as palette_file:
        palette = json.load(palette_file)
    updated = apply_to_running_foot(build_sequences(palette))
    print(f"Updated {updated} running Foot terminal(s)")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
