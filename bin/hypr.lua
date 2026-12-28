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
hl.layer_rule({ match = { namespace = "tui-shot|tui-tear" }, no_anim = true })
-- a window stands 2 cells and 1 row inside its frame; between frames 2 cells across and 1 row down, as in the mockup
hl.config({ general = { border_size = 0, gaps_in = { top = 30, right = 24, bottom = 30, left = 24 }, gaps_out = { top = 40, right = 32, bottom = 40, left = 32 } }, decoration = { rounding = 0, shadow = { enabled = false }, blur = { enabled = true, size = 7, passes = 3, brightness = 0.8, vibrancy = 0.1 } }, animations = { enabled = false } })
-- the glass (tui-frame) already blurs what is behind it: a see-through window on top must not blur it again
hl.window_rule({ match = { class = ".*" }, no_blur = true })
-- the shell's own windows on desktops 4 and 5: { desktop, beside which one, on which side }, as in the mockup
local own = { cpu = { 4 }, processes = { 4, "cpu", "d" }, network = { 4, "processes", "r" }, disks = { 4, "network", "d" }, memory = { 4, "cpu", "r" }, notes = { 5 }, weather = { 5, "notes", "r" }, calendar = { 5, "weather", "d" }, music = { 5, "calendar", "r" } }
hl.window_rule({ match = { class = "org.quickshell", title = "^(cpu|processes|network|disks|memory)$" }, workspace = "4 silent", no_initial_focus = true })
hl.window_rule({ match = { class = "org.quickshell", title = "^(notes|weather|calendar|music)$" }, workspace = "5 silent", no_initial_focus = true })
-- a new window always opens in the bottom right corner: just before it gets its place, the tile in that corner becomes the
-- one that is split, and the new one takes its right or lower half. Floating windows (dialogs) are not touched.
local function corner(id)
    local best, sum
    for _, w in ipairs(hl.get_workspace_windows(id)) do
        if w.mapped and not w.floating and not w.hidden then local s = w.at.x + w.size.x + w.at.y + w.size.y; if not best or s > sum then best, sum = w, s end end
    end
    return best
end
local function sel(w) return "address:" .. w.address end
local function quietly(f) local warp = hl.get_config("cursor:no_warps"); hl.config({ cursor = { no_warps = true } }); f(); hl.config({ cursor = { no_warps = warp } }) end
-- started by a program in a terminal (it inherits KITTY_WINDOW_ID), so nobody asked for the keyboard to go there
local function from_code(w)
    if not w.pid or w.pid <= 0 or w.class == "kitty" or w.class == "host-terminal" then return false end
    local f = io.open("/proc/" .. math.floor(w.pid) .. "/environ", "rb"); if not f then return false end
    local e = "\0" .. (f:read("a") or ""); f:close(); return e:find("\0KITTY_WINDOW_ID=", 1, true) ~= nil
end
local was = nil         -- what had the keyboard just before a window opens
for _, s in ipairs(tui_events or {}) do pcall(function() s:remove() end) end
hl.config({ dwindle = { preserve_split = true, force_split = 2, use_active_for_splits = true } })
tui_events = {
    hl.on("window.open_early", function(w)
        local ok, err = pcall(function()
            was = nil; if not w then return end
            local now = hl.get_active_window(); if now then was = { address = now.address, full = now.fullscreen or 0 } end
            if w.floating then return end
            local o = w.class == "org.quickshell" and own[w.title]
            if o then
                if o[2] then for _, x in ipairs(hl.get_workspace_windows(o[1])) do if x.class == "org.quickshell" and x.title == o[2] then quietly(function() hl.dispatch(hl.dsp.focus({ window = sel(x) })); hl.config({ dwindle = { split_width_multiplier = o[3] == "d" and 2.9 or 0.12 } }) end) end end end
                return
            end
            local ws = w.workspace or hl.get_active_workspace(); if not ws or not now then return end
            -- Hyprland ends maximized and full screen for a new window anyway; done first, the places of the tiles are true
            local f = ws.has_fullscreen and ws.fullscreen_window; if f then hl.dispatch(hl.dsp.window.fullscreen_state({ internal = 0, client = 0, window = sel(f) })) end
            local c = corner(ws.id); if c and c.address ~= now.address then quietly(function() hl.dispatch(hl.dsp.focus({ window = sel(c) })) end) end
        end)
        if not ok then print("tui-desktop corner: " .. tostring(err)) end
    end),
    hl.on("window.open", function(w)
        local ok, err = pcall(function()
            hl.config({ dwindle = { split_width_multiplier = 1.0 } })
            local p = was; was = nil; if not p or not w or p.address == w.address or not from_code(w) then return end
            local old = hl.get_window("address:" .. p.address); if not old or not old.mapped then return end
            quietly(function() hl.dispatch(hl.dsp.focus({ window = "address:" .. p.address })); if p.full > 0 then hl.dispatch(hl.dsp.window.fullscreen_state({ internal = p.full, client = p.full, window = "address:" .. p.address })) end end)
        end)
        if not ok then print("tui-desktop focus: " .. tostring(err)) end
    end)
}
-- night light, pointer, keyboard, see-through apps: written by the settings
pcall(dofile, (os.getenv("XDG_STATE_HOME") or (os.getenv("HOME") .. "/.local/state")) .. "/tui-desktop/live.lua")
