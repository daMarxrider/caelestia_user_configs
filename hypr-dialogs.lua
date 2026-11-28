-- Open dialogs on the workspace of the app that opened them
--
-- misc.initial_workspace_tracking = 2 places a new window on the workspace of
-- the first window that carried its launch token. For an app started from a
-- terminal that's the terminal, so after moving the app elsewhere its dialogs
-- would still pop up next to the terminal.
--
-- This moves a new floating window (dialogs float) to the workspace of the most
-- recently focused other window of the same process. Tiled windows are left
-- alone, so e.g. a new browser window still opens where you are.

local TAG = "dialog-follow"

hl.on("window.open_early", function(win)
    if not win or not win.floating or not win.pid or win.pid <= 1 then return end

    local app
    for _, w in ipairs(hl.get_windows({ mapped = true })) do
        if w.pid == win.pid and w.address ~= win.address and w.workspace then
            if not app or w.focus_history_id < app.focus_history_id then app = w end
        end
    end
    if not app then return end

    local target = app.workspace
    if win.workspace and win.workspace.id == target.id then return end

    local active = hl.get_active_workspace()
    local visible = active and active.id == target.id

    -- off-screen: don't focus it, or Hyprland would switch you to its workspace
    if not visible then hl.dispatch(hl.dsp.window.tag({ tag = "+" .. TAG, window = win })) end

    hl.dispatch(hl.dsp.window.move({
        window = win,
        workspace = target.addressable_name or target.id,
        follow = false,
    }))

    local addr = win.address
    hl.timer(function()
        local w = hl.get_window("address:" .. addr)
        if not w then return end
        if visible then
            -- it was headed for another workspace, so Hyprland opened it unfocused
            hl.dispatch(hl.dsp.focus({ window = w }))
        else
            hl.dispatch(hl.dsp.window.tag({ tag = "-" .. TAG, window = w }))
        end
    end, { timeout = 300, type = "oneshot" })
end)

-- While tagged the window can't take focus. Tagging re-evaluates this dynamic
-- rule right away, before Hyprland decides whether to focus the new window.
hl.window_rule({ match = { tag = TAG }, no_focus = true })
