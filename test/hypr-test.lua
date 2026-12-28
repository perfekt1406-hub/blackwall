-- bin/hypr.lua against a stand-in: lua test/hypr-test.lua
local binds, unbinds, rules = {}, {}, 0
hl = { get_windows = function() return {} end, on = function(e, f) assert(type(f) == "function"); return {} end, bind = function(k, c, o) assert(type(c) == "string", "command"); binds[k] = c end, unbind = function(k) unbinds[k] = true end, dsp = { exec_cmd = function(c) return c end }, layer_rule = function(r) assert(r.match.namespace); rules = rules + 1 end, window_rule = function(r) assert(r.match) end, config = function() end }
DIR = "/x"; local home = os.tmpname(); os.remove(home); os.execute("mkdir -p " .. home .. "/.config/quickshell/state"); local f = io.open(home .. "/.config/quickshell/state/binds.lua", "w"); f:write('kb_launcher = "Y"\nkb_theme = "."\n'); f:close(); local ge = os.getenv; os.getenv = function(n) return n == "HOME" and home or ge(n) end
dofile("bin/hypr.lua"); os.execute("rm -r " .. home)
local bad = 0; local function ok(n, v) if not v then bad = bad + 1; print("FAIL " .. n) end end
ok("own key", binds["SUPER + Y"] == "qs -p /x ipc call tui toggle run" and not binds["SUPER + D"]); ok("symbol key", binds["SUPER + period"] == "qs -p /x ipc call tui nextTheme"); ok("lock", binds["SUPER + Tab"] == "qs -p /x ipc call tui lock"); ok("rules", rules >= 2); for k in pairs(binds) do ok("unbound first: " .. k, unbinds[k]) end; ok("nothing leaks out", kb_launcher == nil)
print(bad == 0 and "key setup ok" or bad .. " FAILED")
