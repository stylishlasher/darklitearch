# Firefox, policies and web applications

DarkLiteArch configures Firefox as the desktop browser and keeps a separate
profile for web applications.

## Open Firefox

Use `Mod+B` or:

```bash
dla browser
```

Bitwarden opens with `Mod+Shift+P`.

## Enterprise policies

Firefox policies are installed at the required system location:

```text
/usr/lib/firefox/distribution/policies.json
```

The policies:

- select DuckDuckGo for normal and private searches;
- disable telemetry, studies, Pocket and sponsored content;
- disable the home page, suggestions, weather, stories and widgets;
- automatically install uBlock Origin, Privacy Badger, SponsorBlock and Dark
  Reader.

The policy file is managed by DarkLiteArch. Review it before editing it and
use the rollback command if you need the previous version restored.

## The isolated `webapp` profile

The profile name is always `webapp`. Launch a URL with:

```bash
dla webapp https://example.com
```

The underlying command is exactly:

```bash
firefox -P webapp --no-remote <URL>
```

The profile contains a dedicated `user.js` and `chrome/userChrome.css`. The
CSS removes browser chrome that is unnecessary in a standalone application
window.

## Manage the profile

```bash
dla webapp install
dla webapp list
dla webapp remove
```

- `install` creates the profile when needed and refreshes the managed files.
- `list` prints the absolute profile path.
- `remove` refuses to remove the default Firefox profile or a profile that is
  currently in use.

DarkLiteArch records whether it created the `webapp` profile. During
`dla uninstall`, a profile that existed before installation is preserved; only
a profile created and owned by DarkLiteArch is removed automatically.

Close the `webapp` profile before running `install` or `remove` if Firefox
reports a lock.

## Backup behavior

Before the managed `user.js`, `userChrome.css` and Firefox profile registry
are changed, DarkLiteArch records their previous state. `dla uninstall`
restores that state and removes the managed web-app profile. See
[Backups and uninstall](backup-uninstall.md).
