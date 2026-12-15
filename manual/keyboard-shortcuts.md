# Keyboard shortcuts

`Mod` means the Super key in the default SwayFX configuration.

## Applications and sessions

| Shortcut | Action |
| --- | --- |
| `Mod+Return` | Open a Foot terminal |
| `Mod+Shift+Return` | Open a Foot terminal that stays open after the command ends |
| `Mod+B` | Open Firefox |
| `Mod+E` | Open Yazi in Foot |
| `Mod+Shift+P` | Open Bitwarden |
| `Mod+Space` | Open the smart launcher |
| `Mod+D` | Open the smart launcher |
| `Mod+V` | Open the clipboard history |
| `Mod+Period` | Open the emoji picker |
| `Mod+T` | Open the theme menu |
| `Mod+M` | Open the DarkLiteArch control center |
| `Mod+L` | Lock the session with swaylock-effects |
| `Mod+Shift+R` | Reload the theme and restart desktop components |
| `Mod+Shift+Q` | Log out of SwayFX |
| `Mod+Shift+BackSpace` | Log out of SwayFX |

## Windows

| Shortcut | Action |
| --- | --- |
| `Mod+Q` | Close the focused window |
| `Mod+F` | Toggle fullscreen |
| `Mod+Shift+Space` | Toggle floating mode |
| `Mod+Shift+E` | Toggle the split layout |
| `Mod+R` | Enter resize mode |

In resize mode, the arrow keys resize the focused container and `Escape` or
`Return` leaves resize mode.

## Focus and movement

| Shortcut | Action |
| --- | --- |
| `Mod+Left` | Focus the window to the left |
| `Mod+Down` | Focus the window below |
| `Mod+Up` | Focus the window above |
| `Mod+Right` | Focus the window to the right |
| `Mod+Shift+Left` | Move the focused window left |
| `Mod+Shift+Down` | Move the focused window down |
| `Mod+Shift+Up` | Move the focused window up |
| `Mod+Shift+Right` | Move the focused window right |

## Workspaces

| Shortcut | Action |
| --- | --- |
| `Mod+1` through `Mod+9` | Switch to workspace 1 through 9 |
| `Mod+Shift+1` through `Mod+Shift+9` | Move the focused window to that workspace |

## Screenshots

| Shortcut | Action |
| --- | --- |
| `Print` | Copy a screenshot to the clipboard |
| `Shift+Print` | Save a screenshot in the Pictures directory |

## Media and brightness

| Shortcut | Action |
| --- | --- |
| `XF86AudioRaiseVolume` | Increase the default sink volume by 5% |
| `XF86AudioLowerVolume` | Decrease the default sink volume by 5% |
| `XF86AudioMute` | Toggle mute on the default sink |
| `XF86MonBrightnessUp` | Increase screen brightness by 10% |
| `XF86MonBrightnessDown` | Decrease screen brightness by 10% |

The complete source is `config/sway/config`. Reload it after manual changes
with `Mod+Shift+R` or `dla sway reload`.
