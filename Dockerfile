# syntax=docker/dockerfile:1
#
# DarkLiteArch ISO builder.
#
# The AUR packages and the local DarkLiteArch package are built by an
# unprivileged builder. The final privileged container is started by
# build-iso.sh because mkarchiso needs mount and loop-device privileges.

FROM archlinux:latest AS aur-deps

RUN for attempt in 1 2 3; do \
      pacman -Syu --needed --noconfirm \
        base-devel \
        cairo \
        gdk-pixbuf2 \
        git \
        json-c \
        libevdev \
        libinput \
        libxcb \
        libxkbcommon \
        mesa \
        meson \
        ninja \
        pam \
        pango \
        pcre2 \
        scenefx \
        scdoc \
        ttf-font \
        wayland \
        wayland-protocols \
        wlroots0.20 \
        xorg-xwayland && exit 0; \
      sleep 5; \
    done; \
    exit 1

RUN useradd --create-home --uid 1000 --shell /bin/bash builder \
    && install -d -o builder -g builder /home/builder

FROM aur-deps AS aur-builder

USER builder
WORKDIR /home/builder

ARG SWAYFX_REPOSITORY=https://aur.archlinux.org/swayfx.git
ARG SWAYLOCK_EFFECTS_REPOSITORY=https://aur.archlinux.org/swaylock-effects.git

RUN for attempt in 1 2 3; do \
      rm -rf swayfx; \
      if git clone --depth 1 "$SWAYFX_REPOSITORY" swayfx; then exit 0; fi; \
      sleep 5; \
    done; \
    exit 1
RUN cd swayfx && makepkg --noconfirm --cleanbuild --clean

RUN for attempt in 1 2 3; do \
      rm -rf swaylock-effects; \
      if git clone --depth 1 "$SWAYLOCK_EFFECTS_REPOSITORY" swaylock-effects; then exit 0; fi; \
      sleep 5; \
    done; \
    exit 1
RUN cd swaylock-effects && makepkg --noconfirm --cleanbuild --clean

FROM aur-deps AS local-package-builder

USER root
COPY . /build
RUN chown -R builder:builder /build

USER builder
WORKDIR /build/packaging/darklitearch-config
RUN makepkg --nodeps --noconfirm --cleanbuild --clean

FROM aur-builder AS local-repo

USER root
COPY --from=local-package-builder \
  /build/packaging/darklitearch-config/*.pkg.tar.zst \
  /out/dla-local-repo/
RUN install -d -m 0755 /out/dla-local-repo \
    && cp /home/builder/swayfx/*.pkg.tar.zst /out/dla-local-repo/ \
    && cp /home/builder/swaylock-effects/*.pkg.tar.zst /out/dla-local-repo/ \
    && repo-add /out/dla-local-repo/dla-local.db.tar.zst \
      /out/dla-local-repo/*.pkg.tar.zst

FROM archlinux:latest AS iso-tools

RUN for attempt in 1 2 3; do \
      pacman -Syu --needed --noconfirm archiso base-devel git && exit 0; \
      sleep 5; \
    done; \
    exit 1

COPY scripts/build-iso-container.sh /usr/local/bin/build-iso-container
RUN chmod 0755 /usr/local/bin/build-iso-container
