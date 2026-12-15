# Troubleshooting

## Check the installation

Run the built-in dependency check:

```bash
dla doctor
```

Each required command is reported as `ok` or `missing`. A non-zero exit code
means at least one component is unavailable.

## Validate desktop component configuration

```bash
dla sway check
dla waybar check
dla fuzzel check
dla mako check
```

The SwayFX check validates the complete configuration and included theme
file. The Waybar check parses the JSON and verifies the stylesheet. Fuzzel
uses its native configuration checker when available. The Mako check parses
all `key=value` settings.

Restart one component after editing its configuration:

```bash
dla sway reload
dla waybar restart
dla mako restart
dla fuzzel restart
```

## Reload the complete desktop

```bash
dla refresh
```

This re-renders the active palette, reloads SwayFX and restarts Waybar and
Mako.

## Inspect logs

```bash
journalctl --user -b
journalctl -b -u greetd.service
journalctl -b -u NetworkManager.service
journalctl -b -u bluetooth.service
```

Use `swaymsg -t get_outputs` to verify that SwayFX recognizes the display.

## Theme or Foot colors are stale

```bash
dla theme reload
dla refresh
```

If an existing Foot window still has old colors, open a new terminal. The
renderer also updates the saved Foot configuration for future windows.

## The greeter does not appear

Verify the service and configuration:

```bash
systemctl status greetd.service
cat /etc/greetd/config.toml
id greeter
```

The installer creates the unprivileged `greeter` account and adds the
available `input`, `video` and `render` groups.

## The launcher cannot find a configuration

```bash
dla fuzzel check
ls -l ~/.config/fuzzel/fuzzel.conf
```

Every launcher invocation passes `--config` explicitly. Reinstall the user
configuration if the file is absent:

```bash
./dla install
```

## Firefox reports that the profile is in use

Close every Firefox window using the `webapp` profile, then retry:

```bash
dla webapp list
dla webapp install
```

The profile lock is checked before managed files are replaced or removed.

## AUR package build fails

Update the package databases and retry:

```bash
sudo pacman -Syu
./dla install
```

The installer removes temporary build dependencies only after the AUR build
and installation succeed. This leaves the toolchain available for diagnosing
a failed build.

## QEMU cannot start

Check the image and firmware first:

```bash
./test-qemu.sh --check
```

If `/dev/kvm` is unavailable, use software acceleration:

```bash
DLA_QEMU_ACCEL=tcg ./test-qemu.sh
```

If OVMF is installed in another directory, set `OVMF_CODE` and `OVMF_VARS`.

## Roll back a broken installation

Preview and then restore:

```bash
dla uninstall --dry-run
dla uninstall
```

Read [Backups and uninstall](backup-uninstall.md) before running the rollback.
