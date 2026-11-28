-- Open new windows on the workspace of the process that spawned them
--
-- When a window opens, walk up its process tree (/proc/<pid>/stat) and look for
-- an ancestor process that already owns a window. If one is found, move the new
-- window (silently) to that window's workspace. Example: Claude running in a
-- terminal on workspace 3 opens an image viewer while you're on workspace 1 ->
-- the viewer lands on workspace 3.
--
-- Background launches (`cmd &`, nohup, setsid) get reparented to PID 1 once
-- the launching shell exits, which breaks the chain. For those, fall back to
-- the CLAUDE_PID environment variable that Claude Code passes to its children.
--
-- This runs on window.open_early, before the window is shown on the current
-- workspace, so it does not briefly appear (and steal focus) there first.
--
-- Only strict ancestors count, not the window's own process, so e.g.
-- `brave --new-window` still opens on the current workspace even though brave
-- already has windows elsewhere.

local function parent_pid(pid)
    local f = io.open("/proc/" .. pid .. "/stat", "r")
    if not f then return nil end
    local stat = f:read("*l")
    f:close()
    -- format: "pid (comm) state ppid ..."; comm may contain spaces/parens
    local ppid = stat and stat:match(".*%) %S+ (%d+)")
    return ppid and tonumber(ppid)
end

-- Value of an environment variable of a process
local function env_of(pid, name)
    local f = io.open("/proc/" .. pid .. "/environ", "rb")
    if not f then return nil end
    local env = f:read("*a")
    f:close()
    if not env then return nil end
    env = "\0" .. env
    local key = "\0" .. name .. "="
    local i = env:find(key, 1, true)
    if not i then return nil end
    local start = i + #key
    local stop = env:find("\0", start, true)
    return env:sub(start, stop and stop - 1 or nil)
end

-- Window owned by pid, preferring the most recently focused one
local function window_of(pid, exclude)
    local best
    for _, w in ipairs(hl.get_windows({ mapped = true })) do
        if w.pid == pid and w.address ~= exclude.address and w.workspace then
            if not best or w.focus_history_id < best.focus_history_id then best = w end
        end
    end
    return best
end

-- First window owned by an ancestor of pid (pid itself excluded)
local function owner_window(pid, win)
    pid = parent_pid(pid)
    for _ = 1, 32 do
        if not pid or pid <= 1 then return nil end
        local owner = window_of(pid, win)
        if owner then return owner end
        pid = parent_pid(pid)
    end
end

hl.on("window.open_early", function(win)
    if not win or not win.pid or win.pid <= 1 then return end

    local owner = owner_window(win.pid, win)
    if not owner then
        local claude = tonumber(env_of(win.pid, "CLAUDE_PID") or "")
        if claude and claude > 1 then
            owner = window_of(claude, win) or owner_window(claude, win)
        end
    end
    if not owner then return end

    local target = owner.workspace
    if win.workspace and win.workspace.id == target.id then return end
    -- like a "workspace N silent" rule: don't focus it, or Hyprland would
    -- switch you over to its workspace (see the no_focus rule at the bottom)
    hl.dispatch(hl.dsp.window.tag({ tag = "+follow-parent", window = win }))
    hl.dispatch(hl.dsp.window.move({
        window = win,
        workspace = target.addressable_name or target.id,
        follow = false,
    }))

    -- drop the tag once the window is mapped so it can be focused normally
    local addr = win.address
    hl.timer(function()
        local w = hl.get_window("address:" .. addr)
        if w then hl.dispatch(hl.dsp.window.tag({ tag = "-follow-parent", window = w })) end
    end, { timeout = 300, type = "oneshot" })
end)

-- While tagged, the window can't take focus. Tagging re-evaluates this dynamic
-- rule right away, before Hyprland decides whether to focus the new window.
hl.window_rule({ match = { tag = "follow-parent" }, no_focus = true })
