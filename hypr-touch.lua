-- Touchscreen gestures for tablet mode (hyprgrass plugin)
--
-- The plugin is loaded by hyprgrass-load.sh after startup, never from here:
-- loading it while the config is first parsed hangs Hyprland. Loading it
-- re-runs this config, and then hl.plugin.hyprgrass exists and the binds below
-- get registered. After a Hyprland update run ~/.config/caelestia/hyprgrass-build.sh

-- Nothing to do without a touchscreen (the same config is shared with a desktop).
-- hyprgrass-load.sh checks as well.
if not require("hypr-devices").has_touchscreen() then return end

hl.on("hyprland.start", function()
    hl.exec_cmd(os.getenv("HOME") .. "/.config/caelestia/hyprgrass-load.sh")
end)

if not hl.plugin.hyprgrass then return end

hl.config({
    plugin = {
        hyprgrass = {
            sensitivity                 = 4.0, -- recommended for tablet-sized screens
            long_press_delay            = 400,
            resize_on_border_long_press = true, -- long-press a border/gap, then drag to resize
            edge_margin                 = 20,
        },
    },
    gestures = {
        workspace_swipe_touch = true,
    },
})

-- 3-finger long-press, then drag: move window
hl.plugin.hyprgrass.bind({
    pattern = { kind = "longpress", fingers = 3 },
    action  = hl.dsp.window.drag(),
    mouse   = true,
})

-- 3-finger tap: toggle floating
hl.plugin.hyprgrass.bind({
    pattern = { kind = "tap", fingers = 3 },
    action  = hl.dsp.window.float(),
})

-- 3-finger swipe down: close window (lift early to cancel)
hl.plugin.hyprgrass.gesture({
    pattern = { kind = "swipe", fingers = 3, direction = "down" },
    action  = "close",
})

-- 3-finger swipe up: fullscreen
hl.plugin.hyprgrass.gesture({
    pattern = { kind = "swipe", fingers = 3, direction = "up" },
    action  = "fullscreen",
})

-- 3-finger swipe left/right: switch workspace
hl.plugin.hyprgrass.gesture({
    pattern = { kind = "swipe", fingers = 3, direction = "horizontal" },
    action  = "workspace",
})

-- 4-finger swipe up: special workspace (same as the touchpad gesture)
hl.plugin.hyprgrass.gesture({
    pattern        = { kind = "swipe", fingers = 4, direction = "up" },
    action         = "special",
    workspace_name = "special",
})

-- Swipe up from bottom edge: caelestia launcher
hl.plugin.hyprgrass.bind({
    pattern = { kind = "edge", origin = "down", direction = "up" },
    action  = hl.dsp.global("caelestia:launcher"),
})

-- Swipe down from top edge: caelestia sidebar
hl.plugin.hyprgrass.bind({
    pattern = { kind = "edge", origin = "up", direction = "down" },
    action  = hl.dsp.global("caelestia:sidebar"),
})

-- Swipe in from the right edge: show all (dashboard/overview)
hl.plugin.hyprgrass.bind({
    pattern = { kind = "edge", origin = "right", direction = "left" },
    action  = hl.dsp.global("caelestia:showall"),
})
