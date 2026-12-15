# Transparent control center

Open the control center with `Mod+M`, or run:

```bash
dla gui
```

The dashboard is a transparent terminal interface built with Python and Rich.
It uses the active DarkLiteArch palette, so its colors follow the selected
theme and wallpaper.

## Dashboard information

The first view shows:

- active theme;
- SwayFX blur radius and opacity;
- Wayland environment and kernel;
- Wi-Fi device and connection state;
- Bluetooth power and paired-device count;
- default audio sink, volume and mute state;
- counts of running user and system services.

## Actions

The action prompt accepts these values:

| Value | Action |
| --- | --- |
| `1` | Select and apply a built-in theme |
| `2` | Change the SwayFX blur radius |
| `3` | Scan for and connect to a Wi-Fi network |
| `4` | Open the Bluetooth manager |
| `5` | Open the audio mixer |
| `6` | Inspect or manage a running user service |
| `0` | Exit the dashboard |

The Wi-Fi action uses NetworkManager. The Bluetooth action opens Blueman when
available. The audio action opens `pavucontrol` when available. The service
action can show, restart or stop a running user service.

Press `Ctrl+C` at any time to exit.

## Fallback mode

Rich is installed as an official Python package. If the module cannot be
loaded, the dashboard still starts and uses a compact plain-text renderer.
Check the Python dependency with:

```bash
python3 -c 'import rich; print(rich.__version__)'
```

## Related commands

```bash
dla theme list
dla theme set <name>
dla theme blur <0-10>
dla refresh
dla doctor
```
