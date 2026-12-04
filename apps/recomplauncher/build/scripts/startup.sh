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

# Launcher data (downloaded ports, settings) lives in the profile's persistent home. Extra flags: RECOMPLAUNCHER_STARTUP_FLAGS.
source /opt/gow/launch-comp.sh
launcher /usr/local/bin/recomplauncher ${RECOMPLAUNCHER_STARTUP_FLAGS}
