#!/usr/bin/env bash
# Loads hyprgrass once Hyprland is running (never during config parsing, which
# hangs Hyprland). Skips with a notification instead of loading when:
#   - the plugin was built for a different Hyprland version (after an update)
#   - the previous load attempt never finished (hang/crash), so a bad build
#     can't lock you out of your desktop twice
set -u

src=$HOME/.local/src/hyprgrass
so=$src/build/src/libhyprgrass.so
stamp=$src/build/built-for-hyprland
guard=${XDG_STATE_HOME:-$HOME/.local/state}/hyprgrass-loading
build=$HOME/.config/caelestia/hyprgrass-build.sh

skip() {
    notify-send -a hyprgrass "Touch gestures disabled" "$1"
    exit 0
}

[[ -f $so && -f $stamp ]] || skip "Plugin not built. Run $build"
running=$(hyprctl version -j | jq -r .commit)
[[ $running == "$(<"$stamp")" ]] || skip "Hyprland was updated. Run $build, then log in again."
[[ -e $guard ]] && skip "The last load attempt never finished (hang or crash). Delete $guard to retry."

mkdir -p "${guard%/*}"
touch "$guard"
out=$(timeout 10 hyprctl plugin load "$so")
if [[ $out != ok ]]; then
    rm -f "$guard"
    skip "Loading failed: $out"
fi

# Only clear the guard once Hyprland is still responsive a while after loading
sleep 10
timeout 5 hyprctl version >/dev/null && rm -f "$guard"
