# Themes, wallpaper palettes and Matugen

DarkLiteArch renders one palette into SwayFX, Waybar, Fuzzel, Mako, Foot,
Fastfetch and the TUI control center. A theme change updates all components
without restarting the session.

## Included themes

```bash
dla theme list
```

The eight built-in themes are:

- Catppuccin Mocha;
- Dracula;
- Everforest;
- Gruvbox Dark;
- Kanagawa;
- Nord;
- Rosé Pine;
- Tokyo Night.

Each preset has its own blur radius and opacity. Catppuccin Mocha is applied
on the first installation.

## Apply a theme

```bash
dla theme set nord
dla theme current
```

Open an interactive menu with:

```bash
dla theme menu
```

The menu lists every built-in theme and images found in common wallpaper
directories.

## Generate a palette from a wallpaper

Matugen extracts a tonal dark palette from an image:

```bash
dla theme wallpaper ~/Pictures/Wallpapers/example.png
```

The command invokes Matugen in dry-run JSON mode, normalizes the result and
renders it through the same unified theme pipeline. The active theme name is
stored as `wallpaper:<file name>`.

Reload the current wallpaper palette without changing the selected theme:

```bash
dla theme reload
```

## Change blur

SwayFX blur accepts an integer radius from 0 to 10:

```bash
dla theme blur 7
```

The value is stored in the active palette and immediately rendered into the
SwayFX configuration. Each built-in preset starts with a different blur and
opacity; changing blur does not alter the selected preset name.

## Inspect the active palette

```bash
dla theme palette
```

The JSON includes the desktop colors, terminal colors, blur, blur passes and
opacity. It is stored at:

```text
~/.config/darklitearch/palette.json
```

## Live terminal updates

Foot receives OSC palette signals when a theme is rendered. Existing Foot
windows update their foreground, background and named terminal colors without
being restarted. The renderer also updates the active configuration so new
terminals use the same palette.

## Reset to the default theme

```bash
dla theme set catppuccin-mocha
dla refresh
```

`dla refresh` reloads SwayFX, restarts Waybar and Mako, and re-renders the
active palette.
