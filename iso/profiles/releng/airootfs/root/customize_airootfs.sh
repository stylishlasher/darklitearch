#!/usr/bin/env bash
set -euo pipefail

printf '[customize] Configuring the local DarkLiteArch repository\n'
install -d -m 0755 /var/cache/dla-repo
cp -a /dla-local-repo/. /var/cache/dla-repo/
cat > /etc/pacman.conf <<'EOF'
[options]
HoldPkg = pacman glibc
Architecture = auto
SigLevel = Required DatabaseOptional
LocalFileSigLevel = Optional
ParallelDownloads = 5

[core]
Server = https://geo.mirror.pkgbuild.com/$repo/os/$arch

[extra]
Server = https://geo.mirror.pkgbuild.com/$repo/os/$arch

[dla-local]
SigLevel = Optional TrustAll
Server = file:///var/cache/dla-repo
EOF

install -d -m 0700 /etc/pacman.d/gnupg
pacman-key --init
pacman-key --populate archlinux

sync_attempt=0
until pacman -Sy --noconfirm; do
  sync_attempt=$((sync_attempt + 1))
  if (( sync_attempt >= 3 )); then
    printf '[customize] error: unable to synchronize package databases\n' >&2
    exit 1
  fi
  sleep 5
done
pacman -S --noconfirm --needed swayfx swaylock-effects darklitearch-config

printf '[customize] Configuring the greeter and live user\n'
if ! id greeter >/dev/null 2>&1; then
  useradd --system --create-home --home-dir /var/lib/greeter \
    --shell /bin/bash greeter
fi
for group_name in input video render; do
  if getent group "$group_name" >/dev/null; then
    usermod --append --groups "$group_name" greeter
  fi
done

if ! id darklite >/dev/null 2>&1; then
  useradd --create-home --home-dir /home/darklite --shell /bin/bash \
    --groups wheel darklite
fi
printf 'darklite:darklite\n' | chpasswd
printf 'root:darklite\n' | chpasswd
for group_name in wheel video input render network lp; do
  if getent group "$group_name" >/dev/null; then
    usermod --append --groups "$group_name" darklite
  fi
done
install -d -m 0750 -o darklite -g darklite /home/darklite
printf 'darklite ALL=(ALL) NOPASSWD: ALL\n' > /etc/sudoers.d/darklitearch
chmod 0440 /etc/sudoers.d/darklitearch

printf 'darklitearch\n' > /etc/hostname
ln -sfn /usr/share/zoneinfo/UTC /etc/localtime
printf 'C.UTF-8\n' > /etc/locale.conf
chmod 0400 /etc/shadow /etc/gshadow
chmod 0750 /root

printf '[customize] Enabling desktop services\n'
install -D -m 0644 -T \
  /usr/share/darklitearch/default/greetd/config.toml \
  /etc/greetd/config.toml
systemctl --root=/ enable greetd.service
systemctl --root=/ enable NetworkManager.service
systemctl --root=/ enable bluetooth.service

printf '[customize] Preparing the live user configuration\n'
runuser -u darklite -- env \
  HOME=/home/darklite \
  XDG_CONFIG_HOME=/home/darklite/.config \
  XDG_DATA_HOME=/home/darklite/.local/share \
  DLA_SKIP_FIREFOX=1 \
  /usr/share/darklitearch/install/user/all.sh

install -d -m 0700 -o darklite -g darklite /home/darklite/.mozilla/firefox
install -d -m 0700 -o darklite -g darklite \
  /home/darklite/.mozilla/firefox/darklitearch-webapp
cat > /home/darklite/.mozilla/firefox/profiles.ini <<'EOF'
[Profile0]
Name=webapp
IsRelative=1
Path=darklitearch-webapp
Default=0
EOF
chown -R darklite:darklite /home/darklite/.mozilla
install -D -m 0644 -T -o darklite -g darklite \
  /usr/share/darklitearch/default/firefox/profile/webapp/user.js \
  /home/darklite/.mozilla/firefox/darklitearch-webapp/user.js
install -D -m 0644 -T -o darklite -g darklite \
  /usr/share/darklitearch/default/firefox/profile/webapp/chrome/userChrome.css \
  /home/darklite/.mozilla/firefox/darklitearch-webapp/chrome/userChrome.css
chown -R darklite:darklite /home/darklite/.config /home/darklite/.local
chmod 0750 /home/darklite

printf '[customize] DarkLiteArch live image is ready\n'
