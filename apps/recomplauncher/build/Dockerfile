# syntax=docker/dockerfile:1.4
ARG BASE_APP_IMAGE=ghcr.io/games-on-whales/base-app:edge

# hadolint ignore=DL3006
FROM ${BASE_APP_IMAGE}

ARG DEBIAN_FRONTEND=noninteractive

# apt resolves the GUI libraries from the .deb itself; these are only the extras the container image needs.
ARG REQUIRED_PACKAGES=" \
    ca-certificates \
    curl \
    xdg-utils \
    libnotify4 \
    libsecret-1-0 \
    vkbasalt \
    "

RUN apt-get update && \
    apt-get install -y --no-install-recommends $REQUIRED_PACKAGES && \
    rm -rf /var/lib/apt/lists/*

# Firefox from Mozilla's official apt repo (the Ubuntu package is a snap shim that does not run in a container; same
# approach as the gow firefox/xfce images). Used for the links inside the launcher (game settings, readmes on GitHub),
# so the user does not need to copy URLs out of the Moonlight stream.
RUN <<_INSTALL_FIREFOX
set -e
apt-get update
apt-get install -y --no-install-recommends wget ca-certificates
install -d -m 0755 /etc/apt/keyrings
wget -q https://packages.mozilla.org/apt/repo-signing-key.gpg -O /etc/apt/keyrings/packages.mozilla.org.asc
echo "deb [signed-by=/etc/apt/keyrings/packages.mozilla.org.asc] https://packages.mozilla.org/apt mozilla main" > /etc/apt/sources.list.d/mozilla.list
printf 'Package: *\nPin: origin packages.mozilla.org\nPin-Priority: 1000\n' > /etc/apt/preferences.d/mozilla
apt-get update
apt-get install -y --no-install-recommends firefox
rm -rf /var/lib/apt/lists/*
# Make links open in Firefox (xdg-open honours BROWSER and the mime defaults)
mkdir -p /etc/xdg /etc/firefox/policies
printf '[Default Applications]\nx-scheme-handler/http=firefox.desktop\nx-scheme-handler/https=firefox.desktop\ntext/html=firefox.desktop\n' > /etc/xdg/mimeapps.list
printf '{"policies":{"AppAutoUpdate":false,"OverrideFirstRunPage":"","OverridePostUpdatePage":"","DontCheckDefaultBrowser":true}}\n' > /etc/firefox/policies/policies.json
_INSTALL_FIREFOX
ENV BROWSER=/usr/bin/firefox
ENV MOZ_ENABLE_WAYLAND=1

# Pinned release (beta). Assets: https://github.com/elripalda/RecompLauncher/releases
ARG RECOMP_VERSION=0.95.0-beta.1
ARG RECOMP_BASE_URL=https://github.com/elripalda/RecompLauncher/releases/download

WORKDIR /tmp
RUN <<_INSTALL_RECOMPLAUNCHER
#!/bin/bash
set -euo pipefail

DEB_NAME="RecompLauncher_${RECOMP_VERSION}_amd64.deb"
echo "Installing ${DEB_NAME}"
curl -fSL "${RECOMP_BASE_URL}/v${RECOMP_VERSION}/${DEB_NAME}" -o recomplauncher.deb
apt-get update
apt-get install -y --no-install-recommends ./recomplauncher.deb
rm -rf /var/lib/apt/lists/* recomplauncher.deb

# Find the installed executable and expose it as 'recomplauncher' (startup.sh calls that name)
PKG=$(dpkg-query -W -f='${Package}\n' | grep -i -E 'recomp' | head -1)
[ -n "${PKG}" ] || { echo "RecompLauncher package not found after install" >&2; exit 1; }
BIN=""
for f in $(dpkg -L "${PKG}" | grep -E '^/(usr/bin|usr/local/bin|opt)/'); do
  if [ -f "$f" ] && [ -x "$f" ]; then BIN="$f"; break; fi
done
if [ -z "${BIN}" ]; then
  echo "RecompLauncher executable not found, package contents:" >&2
  dpkg -L "${PKG}" >&2
  exit 1
fi
ln -sf "${BIN}" /usr/local/bin/recomplauncher
echo "${PKG} installed, binary ${BIN}"
_INSTALL_RECOMPLAUNCHER
WORKDIR /

COPY --chmod=777 scripts/startup.sh /opt/gow/startup-app.sh
# Managed desktop config (taskbar, window buttons); startup.sh installs it into the profile home on every start
COPY --chmod=755 configs/ /opt/recomp-cfg/

# Sway's modifier is left Alt in the base config; use Super so games see Alt (same as the GDLauncher image).
RUN sed -i 's/^set \$mod Mod1$/set $mod Mod4/' /cfg/sway/config && grep -q '^set \$mod Mod4$' /cfg/sway/config

ENV XDG_RUNTIME_DIR=/tmp/.X11-unix

ARG IMAGE_SOURCE
LABEL org.opencontainers.image.source=$IMAGE_SOURCE
