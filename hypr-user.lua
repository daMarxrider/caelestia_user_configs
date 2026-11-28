hl.monitor({
  output = "DP-2",
  mode = "3840x2160@60",
  position = "0x0",
  scale = 1,
})

hl.monitor({
  output = "DP-3",
  mode = "3840x2160@60",
  position = "3840x0",
  scale = 1,
})
hl.config({
  input = {
    kb_layout = "de",
    numlock_by_default = true,
  },
})



hl.monitor({
  output = "eDP-2",
  mode = "1920x1200@120",
  position = "0x0",
  scale = 1,
})
-- Rotating rainbow border on the active window
--
hl.config({
  general = {
    col = {
      active_border = {
        -- Brightness: each colour is rgb(RRGGBB) in hex (00 = off, ff = full).
        -- Lower the numbers to dim, raise them to brighten. Same red at different levels:
        --   rgb(ff0000) = 100% (neon)    rgb(b34d4d) = ~70% (current, soft)
        --   rgb(803737) = ~50% (dim)     rgb(4d2121) = ~30% (very dim)
        -- See-through: use rgba(RRGGBBAA), last two digits = opacity, e.g. rgba(b34d4daa) = ~67%.
        -- Apply with `hyprctl reload`, then refocus a window.
        colors = {
          "rgb(b34d4d)", "rgb(b3804d)", "rgb(b3b34d)", "rgb(4db34d)", "rgb(4db3b3)",
          "rgb(4d80b3)", "rgb(804db3)", "rgb(b34db3)", "rgb(b34d4d)",
        },
        angle = 270,
      },
    },
  },
})
hl.curve("linear", { type = "bezier", points = { { 0, 0 }, { 1, 1 } } })
hl.animation({ leaf = "borderangle", enabled = true, speed = 100, bezier = "linear", style = "loop" })
require("hypr-touch")

-- Windows open on the workspace their launching process was started on, and
-- keep following the first window of that process (e.g. a terminal) when moved
hl.config({ misc = { initial_workspace_tracking = 2 } })
require("hypr-dialogs")

-- Never move the mouse on its own (e.g. to the center of a newly focused dialog)
hl.config({ cursor = { no_warps = true } })

-- ...except when moving focus yourself with Super+arrows: then the cursor
-- follows to the newly focused window, like before
for _, dir in ipairs({ "left", "right", "up", "down" }) do
    hl.unbind("SUPER + " .. dir)
    hl.bind("SUPER + " .. dir, function()
        hl.dispatch(hl.dsp.focus({ direction = dir }))
        local w = hl.get_active_window()
        if w and w.at and w.size then
            hl.dispatch(hl.dsp.cursor.move({ x = w.at.x + w.size.x / 2, y = w.at.y + w.size.y / 2 }))
        end
    end)
end

-- Super+B: open a new browser window on the current workspace
hl.bind("SUPER + B", hl.dsp.exec_cmd("brave --new-window"))
