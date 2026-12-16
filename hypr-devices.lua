-- Hardware checks for device-specific features
--
-- The same config is shared with a desktop that has no touchscreen and no
-- tablet-mode switch. Touch and tablet features start only when these return true.

local M = {}

local function input_devices()
    local f = io.open("/proc/bus/input/devices")
    if not f then return "" end
    local text = f:read("*a")
    f:close()
    return text
end

-- Any input device reporting the SW_TABLET_MODE switch (bit 1 of its SW bitmask)
function M.has_tablet_switch()
    for mask in input_devices():gmatch("B: SW=([^\n]+)") do
        local lowest = tonumber(mask:match("(%x+)%s*$"), 16)
        if lowest and lowest & 2 ~= 0 then return true end
    end
    return false
end

-- Any touchscreen (absolute multitouch device that isn't a touchpad or tablet)
function M.has_touchscreen()
    for block in (input_devices() .. "\n\n"):gmatch("(.-)\n\n") do
        local name = (block:match('N: Name="([^"]*)"') or ""):lower()
        local abs = block:match("B: ABS=([^\n]+)")
        local is_pad = name:find("touchpad") or name:find("stylus") or name:find("pen")
        -- ABS_MT_POSITION_X is bit 53 of the ABS bitmask (lowest word holds bits 0-63)
        if abs and not is_pad then
            local lowest = abs:match("(%x+)%s*$")
            local high = #lowest > 8 and tonumber(lowest:sub(1, #lowest - 8), 16) or 0
            if high & (1 << (53 - 32)) ~= 0 then return true end
        end
    end
    return false
end

return M
