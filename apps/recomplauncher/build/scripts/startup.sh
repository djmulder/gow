#!/bin/bash -e

source /opt/gow/bash-lib/utils.sh

# Run additional startup scripts
for file in /opt/gow/startup.d/* ; do
    if [ -f "$file" ] ; then
        gow_log "[start] Sourcing $file"
        source $file
    fi
done

gow_log "[start] Starting RecompLauncher"

# Managed desktop config (window controls in the waybar toolbar, sway rules), rewritten on every start.
mkdir -p "$HOME/.config/waybar" "$HOME/.config/sway"
cp /opt/recomp-cfg/waybar/config.jsonc "$HOME/.config/waybar/config.jsonc"
cat /cfg/waybar/style.css /opt/recomp-cfg/waybar/style-extra.css > "$HOME/.config/waybar/style.css"
cp /opt/recomp-cfg/sway/custom-cfg "$HOME/.config/sway/custom-cfg"

# Auto-update (RECOMP_AUTO_UPDATE=0 turns it off). The launcher baked into the image lives in /usr and cannot be updated
# from inside the app (fresh container per session, no root). So at start we ask GitHub for the newest release (betas
# included: the project only publishes pre-releases), unpack its .deb into the persistent profile home (no root needed)
# and run that copy. Any failure (offline, timeout, bad download) silently falls back to the baked version.
RECOMP_BIN=/usr/local/bin/recomplauncher
recomp_update() {
    local base="$HOME/.local/share/recomp-update" api tag ver url dir baked_exe new_exe
    api=$(curl -fsS -m 6 "https://api.github.com/repos/elripalda/RecompLauncher/releases?per_page=1") || return 1
    tag=$(printf '%s\n' "$api" | grep -m1 '"tag_name"' | sed -E 's/.*"tag_name": *"v?([^"]+)".*/\1/')
    url=$(printf '%s\n' "$api" | grep -m1 -E '"browser_download_url".*_amd64\.deb"' | sed -E 's/.*"browser_download_url": *"([^"]+)".*/\1/')
    [ -n "$tag" ] && [ -n "$url" ] || return 1
    ver=$(dpkg-query -W -f='${Version}' recomp-launcher 2>/dev/null || true)
    # only newer than the baked version counts
    [ "$tag" != "$ver" ] || return 1
    [ "$(printf '%s\n%s\n' "$ver" "$tag" | sort -V | tail -1)" = "$tag" ] || return 1
    baked_exe=$(readlink -f /usr/local/bin/recomplauncher)
    dir="$base/$tag"
    new_exe="$dir$baked_exe"
    if [ ! -x "$new_exe" ]; then
        rm -rf "$dir" "$dir.tmp"
        mkdir -p "$dir.tmp"
        curl -fsSL -m 120 "$url" -o "$dir.tmp/pkg.deb" || { rm -rf "$dir.tmp"; return 1; }
        dpkg-deb -x "$dir.tmp/pkg.deb" "$dir.tmp/root" || { rm -rf "$dir.tmp"; return 1; }
        mv "$dir.tmp/root" "$dir" && rm -rf "$dir.tmp"
        [ -x "$new_exe" ] || { rm -rf "$dir"; return 1; }
        # keep only the newest unpacked version
        find "$base" -mindepth 1 -maxdepth 1 ! -name "$tag" -exec rm -rf {} +
    fi
    printf '%s\n' "$new_exe"
}
if [ "${RECOMP_AUTO_UPDATE:-1}" != "0" ]; then
    if NEW_BIN=$(recomp_update 2>>"$HOME/recomp-update.log"); then
        gow_log "[start] RecompLauncher auto-update: using $NEW_BIN"
        RECOMP_BIN="$NEW_BIN"
    else
        gow_log "[start] RecompLauncher auto-update: nothing newer (or not reachable), using the baked version"
    fi
fi

# Launcher data (downloaded ports, settings) lives in the profile's persistent home. Extra flags: RECOMPLAUNCHER_STARTUP_FLAGS.
source /opt/gow/launch-comp.sh
launcher "$RECOMP_BIN" ${RECOMPLAUNCHER_STARTUP_FLAGS}
