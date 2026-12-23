#!/bin/sh
# Restores the packaged cosmic-comp (removes the per-display workspace patch).
set -e
[ "$(id -u)" = 0 ] || exec sudo "$0" "$@"
rm -f /usr/bin/cosmic-comp
dpkg-divert --local --rename --remove /usr/bin/cosmic-comp
echo "Restored the packaged cosmic-comp. Log out and back in."
echo "The shortcuts in ~/.config/cosmic/com.system76.CosmicSettings.Shortcuts/v1/custom are still there."
