#!/usr/bin/env bash
# Loads hyprgrass once Hyprland is running (never during config parsing, which
# hangs Hyprland). If Hyprland or one of its libraries changed since the last
# build, rebuilds the plugin first (hyprgrass-build.sh). Skips with a
# notification instead of loading when (exits silently without a touchscreen):
#   - the rebuild failed (e.g. hyprgrass has no release for this Hyprland yet)
#   - the previous load attempt never finished (hang/crash), so a bad build
#     can't lock you out of your desktop twice
set -u

src=$HOME/.local/src/hyprgrass
so=$src/build/src/libhyprgrass.so
stamp=$src/build/built-for-hyprland
guard=${XDG_STATE_HOME:-$HOME/.local/state}/hyprgrass-loading
build=$HOME/.config/caelestia/hyprgrass-build.sh
buildlog=${XDG_STATE_HOME:-$HOME/.local/state}/hyprgrass-build.log

skip() {
    notify-send -a hyprgrass "Touch gestures disabled" "$1"
    exit 0
}

# Nothing to do on machines without a touchscreen (same config is shared with a desktop)
[[ $(hyprctl devices -j | jq '.touch | length') -gt 0 ]] || exit 0

if [[ ! -f $so || ! -f $stamp || "$("$build" --fingerprint)" != "$(<"$stamp")" ]]; then
    notify-send -a hyprgrass "Rebuilding touch gestures" "Hyprland changed, rebuilding hyprgrass in the background."
    nm-online -q -t 60 # the build fetches from GitHub
    mkdir -p "${buildlog%/*}"
    "$build" >"$buildlog" 2>&1 || skip "Automatic rebuild failed: $(tail -n 1 "$buildlog"). Full log: $buildlog"
fi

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
