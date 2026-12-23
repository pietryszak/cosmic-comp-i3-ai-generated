#!/bin/bash
# Builds the patched cosmic-comp from this checkout and installs it in place of the
# packaged one (which is kept as /usr/bin/cosmic-comp.distrib).
# AI-generated, like the patch itself - see PER-DISPLAY-WORKSPACES.md.
#
# Run it as your normal user on Pop!_OS 26.04 with COSMIC; it asks for sudo where needed.
set -euo pipefail

base=2a9fa03 # upstream commit this branch is based on
here=$(dirname "$(readlink -f "$0")")
cd "$here/.."

if [ "$(id -u)" = 0 ]; then
    echo "Run this as your normal user, not as root."
    exit 1
fi

installed=$(dpkg-query -W -f '${Version}' cosmic-comp 2>/dev/null || true)
if [ -z "$installed" ]; then
    echo "The package cosmic-comp is not installed - is this Pop!_OS with COSMIC?"
    exit 1
fi
case "$installed" in
*"~$base"*)
    echo "Installed cosmic-comp ($installed) matches the base of the patch."
    ;;
*)
    echo "WARNING: installed cosmic-comp is $installed,"
    echo "but the patch is based on upstream commit $base. The patched compositor may be"
    echo "older or newer than the other COSMIC components and might not work with them."
    read -r -p "Build and install it anyway? [y/N] " answer
    case "$answer" in y | Y) ;; *) exit 1 ;; esac
    ;;
esac

echo "== Installing build dependencies"
sudo apt-get update
sudo apt-get install -y --no-install-recommends \
    ca-certificates curl git build-essential cmake pkg-config \
    libegl1-mesa-dev libfontconfig-dev libgbm-dev libinput-dev libpixman-1-dev \
    libseat-dev libsystemd-dev libudev-dev libwayland-dev libxcb1-dev \
    libxkbcommon-dev libdisplay-info-dev

# The Rust version is pinned in rust-toolchain.toml; rustup installs exactly that one.
if [ ! -x "$HOME/.cargo/bin/rustup" ]; then
    echo "== Installing rustup"
    curl --proto '=https' --tlsv1.2 -sSf https://sh.rustup.rs |
        sh -s -- -y --profile minimal --default-toolchain none
fi
export PATH="$HOME/.cargo/bin:$PATH"

echo "== Building (this takes a while and needs several GB of RAM and disk)"
cargo build --release --locked

echo "== Installing"
if ! dpkg-divert --list /usr/bin/cosmic-comp | grep -q .; then
    sudo dpkg-divert --local --rename --divert /usr/bin/cosmic-comp.distrib --add /usr/bin/cosmic-comp
fi
sudo install -m755 target/release/cosmic-comp /usr/bin/cosmic-comp
sudo install -m755 "$here/rollback.sh" /usr/local/sbin/cosmic-comp-i3-rollback

shortcuts="$HOME/.config/cosmic/com.system76.CosmicSettings.Shortcuts/v1/custom"
if [ -e "$shortcuts" ] && ! cmp -s "$here/shortcuts.ron" "$shortcuts"; then
    echo "You already have custom shortcuts in $shortcuts - not touching them."
    echo "Merge $here/shortcuts.ron into that file by hand."
else
    mkdir -p "$(dirname "$shortcuts")"
    cp "$here/shortcuts.ron" "$shortcuts"
    echo "Shortcuts installed in $shortcuts"
fi

echo
echo "Done. Log out and back in to start the patched compositor."
echo "To undo: sudo cosmic-comp-i3-rollback"
