#!/usr/bin/env bash
# Builds hyprgrass at the commit its authors pinned for the installed Hyprland
# and records a fingerprint of the Hyprland stack it was built against
# (checked by hyprgrass-load.sh, which runs this automatically at login when the
# fingerprint changed). Running it by hand still works; log in again afterwards.
#
#   hyprgrass-build.sh --fingerprint   print the fingerprint of the installed stack
set -euo pipefail

# ABI string of the installed Hyprland plus the exact package versions of the
# libraries plugins compile against, so package rebuilds (pkgrel bumps) also count.
fingerprint() {
    Hyprland --version | grep -oP 'Version ABI string: \K\S+'
    pacman -Q hyprland aquamarine hyprutils hyprgraphics hyprcursor hyprlang hyprwire 2>/dev/null
}

if [[ ${1:-} == --fingerprint ]]; then
    fingerprint
    exit 0
fi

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
fingerprint > build/built-for-hyprland
rm -f "${XDG_STATE_HOME:-$HOME/.local/state}/hyprgrass-loading"

echo "Built hyprgrass ${pin:0:7} for Hyprland ${commit:0:7}."
