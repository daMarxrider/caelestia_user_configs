#!/usr/bin/env bash
# Builds hyprgrass at the commit its authors pinned for the installed Hyprland
# and records which Hyprland it was built for (checked by hyprgrass-load.sh).
# Run this after every Hyprland update, then log out and back in.
set -euo pipefail

src=$HOME/.local/src/hyprgrass
commit=$(Hyprland --version | grep -oP 'at commit \K[0-9a-f]{40}')

cd "$src"
git fetch -q origin
pin=$(git show origin/main:hyprpm.toml | grep -oP "\[\"$commit\", \"\K[0-9a-f]{40}") || {
    echo "hyprgrass has no release for Hyprland $commit yet, try again in a few days." >&2
    exit 1
}

rm -f build/built-for-hyprland
git checkout -q "$pin"
git submodule update --init -q
if [[ -d build ]]; then meson setup --reconfigure build; else meson setup build; fi
ninja -C build
echo "$commit" > build/built-for-hyprland
rm -f "${XDG_STATE_HOME:-$HOME/.local/state}/hyprgrass-loading"

echo "Built hyprgrass ${pin:0:7} for Hyprland ${commit:0:7}. Log out and back in to load it."
