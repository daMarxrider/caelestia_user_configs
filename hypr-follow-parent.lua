-- Open new windows on the workspace of the process that spawned them
--
-- When a window opens, walk up its process tree (/proc/<pid>/stat) and look for
-- an ancestor process that already owns a window. If one is found, move the new
-- window (silently) to that window's workspace. Example: Claude running in a
-- terminal on workspace 3 opens an image viewer while you're on workspace 1 ->
-- the viewer lands on workspace 3.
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

hl.on("window.open", function(win)
    if not win or not win.pid or win.pid <= 1 then return end

    local pid = parent_pid(win.pid)
    for _ = 1, 32 do
        if not pid or pid <= 1 then return end
        local owner = window_of(pid, win)
        if owner then
            local target = owner.workspace
            if win.workspace and win.workspace.id == target.id then return end
            hl.dispatch(hl.dsp.window.move({
                window = win,
                workspace = target.addressable_name or target.id,
                follow = false,
            }))
            return
        end
        pid = parent_pid(pid)
    end
end)
