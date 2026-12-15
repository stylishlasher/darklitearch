# Installing DarkLiteArch on Arch Linux

DarkLiteArch installs a complete SwayFX desktop on an existing Arch Linux
system. The installer expects a configured network, a regular user with
`sudo` access and the standard `base` package set.

## Obtain the source

The archive method does not require Git on the destination system:

```bash
sudo pacman -S --needed --noconfirm curl
mkdir -p ~/src
curl -L https://github.com/stylishlasher/darklitearch/archive/refs/heads/main.tar.gz \
  | tar -xz -C ~/src
cd ~/src/darklitearch-main
```

A Git checkout is also supported:

```bash
sudo pacman -S --needed --noconfirm git
git clone https://github.com/stylishlasher/darklitearch.git ~/src/darklitearch
cd ~/src/darklitearch
```

## Run the installer

```bash
./dla install
```

The installer performs these steps:

1. Updates and installs the official desktop package set.
2. Installs `base-devel` and Git temporarily as build dependencies.
3. Clones and builds `yay-bin` with `makepkg -si` when `yay` is not present.
4. Builds and installs `swayfx` and `swaylock-effects` from the AUR.
5. Removes the temporary build dependencies that were not already installed.
6. Installs system defaults, the `greeter` account and the greetd session.
7. Backs up every existing configuration file before replacing it.
8. Installs the SwayFX, Waybar, Fuzzel, Foot, Mako and Fastfetch user
   configuration.
9. Creates the isolated Firefox `webapp` profile and installs Firefox policies.

The build dependencies are not part of the permanent desktop package list.
The installer records whether they existed beforehand and removes only the
packages it introduced.

## Start the desktop

Log out or reboot after installation. The greetd login screen appears on the
first virtual terminal. Select the DarkLiteArch session if the session chooser
is shown, then log in with an existing desktop user.

The installer enables these system services where they are available:

- `greetd.service` for the login screen;
- `NetworkManager.service` for network connections;
- `bluetooth.service` for Bluetooth adapters.

Desktop sessions use systemd-logind and polkit for seat and administrative
access.

Check the result with:

```bash
dla doctor
```

## Update an existing installation

Pull the new source and run the installer again:

```bash
cd ~/src/darklitearch
git pull --ff-only
./dla install
```

A new timestamped backup session is created before any managed file is
replaced. See [Backups and uninstall](backup-uninstall.md).

## Remove the installation

Use the rollback command instead of deleting files manually:

```bash
dla uninstall --dry-run
dla uninstall
```

The command restores the latest backup for each managed path and removes
DarkLiteArch-managed symlinks and state. Review
[Backups and uninstall](backup-uninstall.md) before running it.
