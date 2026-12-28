-- Live changes for the running session only: hyprctl reload takes all of them back. DIR is set by bin/tui-desktop.
local ipc = "qs -p " .. DIR .. " ipc call tui "
local k = { launcher = "D", sidepanel = "S", lock = "Tab", power = "GRAVE", settings = "I", wallpapers = "W", colorpicker = "SHIFT + C", theme = "period", todo = "C", clipboard = "V", record = "R", shot = "Delete", shot_area = "SHIFT + Delete", ocr = "SHIFT + F12" }
-- the user's own choices from Settings > Keybinds
local f = os.getenv("HOME") .. "/.config/quickshell/state/binds.lua"
local fh = io.open(f, "r")
if fh then fh:close(); local env = setmetatable({}, { __index = _G }); local chunk = loadfile(f, "t", env); if chunk then pcall(chunk) end; for n in pairs(k) do if type(env["kb_" .. n]) == "string" then k[n] = env["kb_" .. n] end end end
local names = { ["."] = "period", [","] = "comma", ["/"] = "slash", ["`"] = "grave" }
local done = 0
local function set(key, cmd, opts) key = names[key] or key; pcall(hl.unbind, key); local ok, err = pcall(hl.bind, key, hl.dsp.exec_cmd(ipc .. cmd), opts); if ok then done = done + 1 else print("tui-desktop: " .. key .. ": " .. tostring(err)) end end
local function super(key, cmd) set("SUPER + " .. (names[key] or key), cmd) end
super(k.launcher, "toggle run"); super(k.sidepanel, "toggle side"); super("SHIFT + N", "toggle notices"); super(k.lock, "lock"); super(k.power, "toggle power"); super(k.settings, "toggle settings"); super(k.wallpapers, "toggle walls"); super(k.colorpicker, "color"); super(k.theme, "nextTheme"); super(k.todo, "toggle calendar"); super(k.clipboard, "toggle clipboard"); super(k.record, "record"); super("N", "toggle note"); super("SHIFT + B", "toggle bluetooth")
set(k.shot, "screen"); set(k.shot_area, "shot"); set(k.ocr, "shot")
set("XF86MonBrightnessUp", "brightness 1", { locked = true, repeating = true }); set("XF86MonBrightnessDown", "brightness -1", { locked = true, repeating = true })
hl.layer_rule({ match = { namespace = "tui-bar|tui-pop|tui-frame" }, blur = true, ignore_alpha = 0.2 })
hl.layer_rule({ match = { namespace = "tui-shot" }, no_anim = true })
-- a window stands 2 cells and 1 row inside its frame; between frames 2 cells across and 1 row down, as in the mockup
hl.config({ general = { border_size = 0, gaps_in = { top = 30, right = 24, bottom = 30, left = 24 }, gaps_out = { top = 40, right = 32, bottom = 40, left = 32 } }, decoration = { rounding = 0, shadow = { enabled = false }, blur = { enabled = true, size = 7, passes = 3, brightness = 0.8, vibrancy = 0.1 } }, animations = { enabled = false } })
-- the glass (tui-frame) already blurs what is behind it: a see-through window on top must not blur it again
hl.window_rule({ match = { class = ".*" }, no_blur = true })
-- a new window always opens in the bottom right corner: just before it gets its place, the tile in that corner becomes the
-- one that is split, and the new one takes its right or lower half. Floating windows (dialogs) are not touched.
local function corner(id)
    local best, sum
    for _, w in ipairs(hl.get_workspace_windows(id)) do
        if w.mapped and not w.floating and not w.hidden then local s = w.at.x + w.size.x + w.at.y + w.size.y; if not best or s > sum then best, sum = w, s end end
    end
    return best
end
if tui_corner then pcall(function() tui_corner:remove() end) end
hl.config({ dwindle = { force_split = 2, use_active_for_splits = true } })
tui_corner = hl.on("window.open_early", function(w)
    local ok, err = pcall(function()
        if not w or w.floating then return end
        local ws = w.workspace or hl.get_active_workspace(); local now = hl.get_active_window()
        if not ws or not now then return end
        -- Hyprland ends maximized and full screen for a new window anyway; done first, the places of the tiles are true
        local f = ws.has_fullscreen and ws.fullscreen_window; if f then hl.dispatch(hl.dsp.window.fullscreen_state({ internal = 0, client = 0, window = "address:" .. f.address })) end
        local c = corner(ws.id); if not c or c.address == now.address then return end
        local warp = hl.get_config("cursor:no_warps"); hl.config({ cursor = { no_warps = true } })
        hl.dispatch(hl.dsp.focus({ window = "address:" .. c.address })); hl.config({ cursor = { no_warps = warp } })
    end)
    if not ok then print("tui-desktop corner: " .. tostring(err)) end
end)
