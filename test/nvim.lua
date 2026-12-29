-- the Neovim skin: nvim --clean --headless -l test/nvim.lua (from the blackwall folder)
local bad, n = 0, 0
local function ok(name, v, more) n = n + 1; if not v then bad = bad + 1; print("FAIL " .. name .. (more and ": " .. tostring(more) or "")) end end
local state = vim.fn.tempname(); vim.fn.mkdir(state .. "/blackwall", "p"); vim.env.XDG_STATE_HOME = state
local function set(theme) local f = io.open(state .. "/new", "w"); f:write(vim.json.encode({ theme = theme })); f:close(); os.rename(state .. "/new", state .. "/blackwall/settings.json") end
vim.opt.rtp:prepend(vim.fn.getcwd() .. "/nvim")
local B = require("blackwall")
-- the colours are those of the shell
local js = table.concat(vim.fn.readfile("engine/Cells.js"), "\n")
for k, v in js:match("var C = {(.-)}"):gmatch('(%w+): "(#%x+)"') do if B.themes.mono[k] then ok("mono " .. k, B.themes.mono[k] == v, v) end end
for name, body in js:gmatch('\n    (%w+): (%b{})') do if B.themes[name] then for _, k in ipairs({ "lab", "val", "dim", "low", "pane" }) do local v = body:match(k .. ': "(#%x+)"'); ok(name .. " " .. k, v and B.themes[name][k] == v, v) end end end
-- every theme loads, and text can be read on its pane (3 to 1 for the faint parts, 7 to 1 for text)
local function lum(c) local s = 0; for i, f in ipairs({ .2126, .7152, .0722 }) do local v = math.floor(c / 256 ^ (3 - i)) % 256 / 255; s = s + f * (v <= .03928 and v / 12.92 or ((v + .055) / 1.055) ^ 2.4) end; return s end
local function contrast(a, b) a, b = lum(a), lum(b); if a < b then a, b = b, a end; return (a + .05) / (b + .05) end
local want = { Normal = 7, Statement = 4.5, Function = 4.5, String = 4.5, Comment = 3, Operator = 4.5, Delimiter = 3, Search = 4.5, CurSearch = 4.5, PmenuSel = 4.5, Pmenu = 7, NormalFloat = 7, BlackwallKey = 4.5, TabLineSel = 4.5 }
for theme in pairs(B.themes) do
  set(theme); B.load(); ok("theme " .. theme, B.theme == theme and vim.g.colors_name == "blackwall")
  local pane = tonumber(B.themes[theme].pane:sub(2), 16)
  for g, min in pairs(want) do local h = vim.api.nvim_get_hl(0, { name = g, link = false }); local c = contrast(h.fg, h.bg or pane); ok(theme .. " " .. g .. " can be read", c >= min, ("%.1f"):format(c)) end
  ok(theme .. ": glass shows", vim.api.nvim_get_hl(0, { name = "Normal" }).bg == nil)
end
-- a theme chosen in blackwall arrives by itself; not when another colour scheme is in use
set("mono"); B.setup(); set("purple"); vim.wait(2000, function() return B.theme == "purple" end, 20); ok("follows the theme", B.theme == "purple", B.theme)
vim.cmd.colorscheme("habamax"); set("red"); vim.wait(400); ok("leaves another colour scheme alone", vim.g.colors_name == "habamax" and B.theme == "purple"); vim.cmd.colorscheme("blackwall")
-- the bars
local function show(s, win) return vim.api.nvim_eval_statusline(s, { winid = win, use_winbar = false, maxwidth = 150 }).str end
vim.cmd.edit("engine/Cells.js"); local s = show(vim.o.statusline); ok("status line", s:find("^ NORMAL   engine/Cells.js") and s:find("type javascript") and s:find("ln 1/%d+   col 1"), s)
ok("branch", vim.b.blackwall_branch == nil or s:find("git " .. vim.pesc(vim.b.blackwall_branch)), s)
local one = vim.wo.winbar; vim.cmd.vsplit(); vim.wait(300, function() return vim.wo.winbar ~= "" end, 10); ok("names on splits only", one == "" and vim.wo.winbar ~= ""); vim.cmd.close(); vim.wait(300, function() return vim.wo.winbar == "" end, 10); ok("gone with one window", vim.wo.winbar == "")
vim.cmd.tabnew({ args = { "100%name" }, magic = { file = false } }); ok("tabs", show(vim.o.tabline):find("^ 1 Cells.js  2 100%%name "), show(vim.o.tabline)); ok("odd file name", show(vim.o.statusline):find("100%%name"), show(vim.o.statusline))
ok("no messages", vim.v.errmsg == "", vim.v.errmsg); vim.fn.delete(state, "rf")
print(bad == 0 and ("nvim skin: all %d pass"):format(n) or bad .. " FAILED"); os.exit(bad == 0 and 0 or 1)
