# Backups, rollback and uninstall

DarkLiteArch creates a timestamped backup before replacing an existing
managed file. This applies to user configuration, system defaults, Firefox
policy files and the Firefox web-app profile files.

## Backup registry

The user registry is stored at:

```text
~/.local/state/darklitearch/backups.json
```

Privileged system backups use a separate root-owned registry and store:

```text
/var/lib/darklitearch/backups.json
/var/lib/darklitearch/backups/<session>/system/
```

Keeping the system registry outside the home directory prevents a modified
user-owned manifest from becoming a privileged write instruction. The system
helper accepts only the exact DarkLiteArch paths it manages and verifies
backup ownership and checksums before restoration.

User backup payloads are stored below:

```text
~/.local/state/darklitearch/backups/<session>/user/
```

Each session ID contains a UTC timestamp, scope, process ID and random suffix.
The registry records whether the destination existed, its type, permissions,
ownership and the location of the backup payload. A destination that did not
exist before the first installation is recorded as missing, so uninstall can
remove the new file.

The first entry for each destination is marked as its original baseline.
Later installation sessions keep their own timestamped copies without
replacing that baseline. `dla uninstall` restores the baseline, while a
manual `dla-backup restore` uses the latest entry unless `--baseline` is
given.

## Inspect backups

The helper is installed as `dla-backup`:

```bash
dla-backup list --scope user
dla-backup restore --scope user --dry-run
sudo dla-backup list --scope system
sudo dla-backup restore --scope system --dry-run
```

The dry-run output lists each path as `restore`, `remove` or `leave missing`.

## Preview uninstall

```bash
dla uninstall --dry-run
```

The preview shows the user and system paths that would be restored, whether
the `darklitearch-config` package would be removed, and which managed
symlinks and web-app data are cleaned up.

## Run uninstall

```bash
dla uninstall
```

The command asks for confirmation. For a non-interactive session:

```bash
dla uninstall --yes
```

Uninstall performs these operations in order:

1. Removes the `darklitearch-config` package when it is installed.
2. Removes the Firefox web-app profile only when DarkLiteArch recorded that
   it created that profile. A pre-existing profile named `webapp` is kept.
3. Restores the original baseline backup for every user path.
4. Restores original system baselines with elevated permissions.
5. Removes managed `~/.local/bin/dla*` symlinks through the backup registry.
6. Removes empty DarkLiteArch user-state directories.

The package is removed before restoration so pacman cannot delete a restored
file again.

## Reinstall after rollback

Running `dla install` again starts a new backup session and preserves a
timestamped copy of the currently installed file. Rollback still restores
the original baseline captured by the first installation. The newer copy
remains available in the backup store for manual recovery.

## Safety notes

- Close Firefox before uninstalling its managed profile.
- Keep the registry and backup directory until the rollback is verified.
- System restoration only accepts the explicit system paths managed by
  DarkLiteArch.
- User restoration is restricted to paths under the current home directory.
- Review the dry-run output before using `--yes`.
