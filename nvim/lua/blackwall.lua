-- blackwall for Neovim: the colours of the shell, and its labels for the status line, the tabs and split windows.
--   vim.opt.rtp:prepend(vim.fn.expand("~/blackwall/nvim")); require("blackwall").setup()     all of it
--   :colorscheme blackwall                                                                   the colours only
-- The background stays empty, so the glass behind the terminal shows. The theme is the one chosen in blackwall.
local M = {}

-- the same values as C and THEMES in engine/Cells.js (test/nvim.lua compares them)
M.themes = {
  mono = { lab = "#ffffff", val = "#d2d2d2", dim = "#9a9a9a", low = "#6e6e6e", pane = "#000000" },
  red = { lab = "#ff5663", val = "#f3d3d3", dim = "#c08a8c", low = "#8f4a50", pane = "#0e0204" },
  blue = { lab = "#58a9ff", val = "#d2e0f3", dim = "#8aa2c2", low = "#46658f", pane = "#02060f" },
  purple = { lab = "#b98aff", val = "#e2d6f5", dim = "#a592c4", low = "#6b5296", pane = "#080310" },
}
local folder = (vim.env.XDG_STATE_HOME or vim.fs.normalize("~/.local/state")) .. "/blackwall"

-- from colour a to colour b, f = 0 to 1
local function mix(a, b, f)
  local o = "#"
  for i = 2, 6, 2 do
    local p, q = tonumber(a:sub(i, i + 1), 16), tonumber(b:sub(i, i + 1), 16)
    o = o .. ("%02x"):format(math.floor(p + (q - p) * f + 0.5))
  end
  return o
end

-- the theme chosen in blackwall's settings
function M.current()
  local f = io.open(folder .. "/settings.json")
  if not f then return "mono" end
  local ok, set = pcall(vim.json.decode, f:read("a"))
  f:close()
  return ok and type(set) == "table" and M.themes[set.theme] and set.theme or "mono"
end

function M.groups(theme)
  local T = M.themes[theme]
  local stops = { { 0, "#000000" }, { 0x6e, T.low }, { 0x9a, T.dim }, { 0xd2, T.val }, { 0xff, T.lab } }
  -- a grey in this theme, as tone() in Cells.js does it
  local function g(v)
    local i = 2
    while i < 5 and v > stops[i][1] do i = i + 1 end
    return mix(stops[i - 1][2], stops[i][2], (v - stops[i - 1][1]) / (stops[i][1] - stops[i - 1][1]))
  end
  -- white (or the theme's hue) at that strength on the glass
  local function w(a) return mix(T.pane, T.lab, a) end
  local lab, val, dim, ink = T.lab, T.val, T.dim, "#000000"
  local label = { fg = ink, bg = lab, bold = true }
  local pop = w(.06)
  return {
    -- the editor
    Normal = { fg = val }, NormalNC = { fg = val }, Cursor = { fg = ink, bg = lab }, TermCursor = { fg = ink, bg = lab },
    CursorLine = { bg = w(.08) }, CursorColumn = { bg = w(.08) }, ColorColumn = { bg = w(.05) },
    LineNr = { fg = g(0x5e) }, CursorLineNr = { fg = lab, bold = true }, SignColumn = {}, FoldColumn = { fg = g(0x5e) }, Folded = { fg = dim, bg = w(.08) },
    Visual = { bg = w(.25) }, VisualNOS = { bg = w(.25) }, Search = { fg = ink, bg = dim }, CurSearch = label, IncSearch = label, Substitute = label,
    MatchParen = { fg = lab, bg = w(.3), bold = true }, NonText = { fg = g(0x48) }, Whitespace = { fg = g(0x48) }, SpecialKey = { fg = g(0x48) }, EndOfBuffer = { fg = g(0x48) },
    Conceal = { fg = dim }, Directory = { fg = lab, bold = true }, Title = { fg = lab, bold = true }, QuickFixLine = { bg = w(.15), bold = true },
    WinSeparator = { fg = w(.3) }, StatusLine = { fg = val }, StatusLineNC = { fg = dim }, WinBar = { fg = val }, WinBarNC = { fg = dim },
    TabLine = { fg = dim }, TabLineFill = {}, TabLineSel = { fg = lab, bg = w(.22), bold = true },
    MsgArea = { fg = val }, MsgSeparator = { fg = w(.3) }, ModeMsg = { fg = dim }, MoreMsg = { fg = dim }, Question = { fg = lab, bold = true },
    ErrorMsg = label, WarningMsg = { fg = lab, bold = true }, OkMsg = { fg = val },
    -- pop-ups: a thin line around, the title as a label, the chosen row inverted
    NormalFloat = { fg = val, bg = pop }, FloatBorder = { fg = w(.4), bg = pop }, FloatTitle = label, FloatFooter = { fg = dim, bg = pop },
    Pmenu = { fg = val, bg = pop }, PmenuBorder = { fg = w(.4), bg = pop }, PmenuSel = label, PmenuKind = { fg = dim, bg = pop }, PmenuKindSel = { fg = ink, bg = lab },
    PmenuExtra = { fg = dim, bg = pop }, PmenuExtraSel = { fg = ink, bg = lab }, PmenuMatch = { fg = lab, bg = pop, bold = true }, PmenuMatchSel = { fg = ink, bg = lab, bold = true, underline = true },
    PmenuSbar = { bg = pop }, PmenuThumb = { bg = w(.4) }, WildMenu = label, ComplMatchIns = { fg = dim },
    -- code: brightness, bold and italics carry the meaning
    Comment = { fg = g(0x7a), italic = true }, SpecialComment = { fg = dim, bold = true }, Todo = { fg = lab, bg = w(.22), bold = true },
    Statement = { fg = lab, bold = true }, Keyword = { link = "Statement" }, Operator = { fg = dim }, PreProc = { fg = dim, bold = true },
    Function = { fg = lab }, Identifier = { fg = val }, Type = { fg = val, italic = true }, Constant = { fg = val, bold = true },
    String = { fg = g(0xa8) }, Character = { link = "String" }, Number = { fg = lab }, Boolean = { fg = lab, italic = true }, Float = { link = "Number" },
    Special = { fg = g(0xc0) }, SpecialChar = { fg = lab }, Tag = { fg = lab }, Delimiter = { fg = g(0x8c) }, Underlined = { underline = true }, Error = label,
    ["@variable"] = { fg = val }, ["@variable.builtin"] = { fg = val, italic = true }, ["@variable.parameter"] = { fg = val, italic = true },
    ["@variable.member"] = { fg = g(0xc0) }, ["@property"] = { fg = g(0xc0) }, ["@module"] = { fg = g(0xc0) }, ["@constructor"] = { fg = lab }, ["@constructor.lua"] = { link = "Delimiter" },
    ["@function.builtin"] = { fg = lab }, ["@constant.builtin"] = { fg = lab, italic = true }, ["@punctuation"] = { link = "Delimiter" }, ["@string.escape"] = { link = "SpecialChar" },
    ["@markup.heading"] = { fg = lab, bold = true }, ["@markup.raw"] = { fg = g(0xc0), bg = w(.08) }, ["@markup.link"] = { fg = dim, underline = true }, ["@markup.quote"] = { fg = dim, italic = true },
    ["@markup.strong"] = { fg = lab, bold = true }, ["@markup.italic"] = { italic = true }, ["@markup.strikethrough"] = { fg = g(0x7a), strikethrough = true }, ["@markup.list"] = { fg = dim },
    -- changes: new text is bright on a pane, removed text is struck out
    DiffAdd = { fg = lab, bg = w(.16) }, DiffChange = { bg = w(.08) }, DiffText = { fg = lab, bg = w(.3), bold = true }, DiffDelete = { fg = g(0x6e), strikethrough = true },
    Added = { fg = lab }, Changed = { fg = dim }, Removed = { fg = g(0x6e), strikethrough = true },
    -- problems: the worse, the brighter; an error is an inverted label
    DiagnosticError = { fg = lab, bold = true }, DiagnosticWarn = { fg = val }, DiagnosticInfo = { fg = dim }, DiagnosticHint = { fg = g(0x7a) }, DiagnosticOk = { fg = dim },
    DiagnosticSignError = label, DiagnosticSignWarn = { fg = lab, bg = w(.22), bold = true },
    DiagnosticUnderlineError = { undercurl = true, sp = lab }, DiagnosticUnderlineWarn = { undercurl = true, sp = dim }, DiagnosticUnderlineInfo = { underdotted = true, sp = dim },
    DiagnosticUnderlineHint = { underdotted = true, sp = g(0x7a) }, DiagnosticUnnecessary = { fg = g(0x7a) }, DiagnosticDeprecated = { strikethrough = true, sp = dim },
    SpellBad = { undercurl = true, sp = lab }, SpellCap = { undercurl = true, sp = dim }, SpellLocal = { undercurl = true, sp = dim }, SpellRare = { underdotted = true, sp = dim },
    LspReferenceText = { bg = w(.15) }, LspReferenceRead = { bg = w(.15) }, LspReferenceWrite = { bg = w(.15), underline = true }, LspInlayHint = { fg = g(0x6e), italic = true }, LspSignatureActiveParameter = { fg = lab, bold = true, underline = true },
    -- the bars
    BlackwallLabel = label, BlackwallSlab = { fg = lab, bg = w(.15), bold = true }, BlackwallKey = { fg = dim }, BlackwallValue = { fg = val },
  }
end

function M.load()
  M.theme = M.current()
  vim.cmd("highlight clear")
  vim.g.colors_name = "blackwall"
  for name, look in pairs(M.groups(M.theme)) do vim.api.nvim_set_hl(0, name, look) end
  M.follow()
end

-- another theme in blackwall: every open Neovim takes it at once
function M.follow()
  if M.watch or not vim.uv.fs_stat(folder) then return end
  M.watch = vim.uv.new_fs_event()
  M.watch:start(folder, {}, vim.schedule_wrap(function(_, file)
    if file and not file:find("^settings%.json") then return end
    if vim.g.colors_name == "blackwall" and M.current() ~= M.theme then
      M.load()
      vim.cmd("redraw!")
    end
  end))
end

local modes = { n = "NORMAL", i = "INSERT", v = "VISUAL", V = "V-LINE", ["\22"] = "V-BLOCK", s = "SELECT", S = "S-LINE", ["\19"] = "S-BLOCK", R = "REPLACE", c = "COMMAND", r = "PROMPT", ["!"] = "SHELL", t = "TERMINAL" }

-- one reading, as in blackwall's bars: the name dim, the value bright
local function item(name, value) return "%#BlackwallKey#" .. name .. " %#BlackwallValue#" .. tostring(value):gsub("%%", "%%%%") .. "   " end

function M.status()
  local left = "%#BlackwallLabel# " .. (modes[vim.api.nvim_get_mode().mode:sub(1, 1)] or "NORMAL") .. " "
  local rec = vim.fn.reg_recording()
  if rec ~= "" then left = left .. "%#BlackwallSlab# rec " .. rec .. " " end
  left = left .. "%#BlackwallValue#  %<%f" .. (vim.bo.modified and " +" or "") .. (vim.bo.readonly and "  read only" or "")
  local right, n = "", vim.diagnostic.count(0)
  local err, warn = n[vim.diagnostic.severity.ERROR], n[vim.diagnostic.severity.WARN]
  if err then right = right .. "%#BlackwallLabel# err " .. err .. " %*  " end
  if warn then right = right .. item("warn", warn) end
  if vim.b.blackwall_branch then right = right .. item("git", vim.b.blackwall_branch) end
  if vim.bo.filetype ~= "" then right = right .. item("type", vim.bo.filetype) end
  return left .. "%=  " .. right .. "%#BlackwallKey#ln %#BlackwallValue#%l/%L   %#BlackwallKey#col %#BlackwallValue#%-3v"
end

-- the tabs look like the desktops in blackwall's bottom line
function M.tabs()
  local o = ""
  for i, tab in ipairs(vim.api.nvim_list_tabpages()) do
    local name = vim.fs.basename(vim.api.nvim_buf_get_name(vim.api.nvim_win_get_buf(vim.api.nvim_tabpage_get_win(tab))))
    o = o .. ("%%#%s#%%%dT %d %s "):format(tab == vim.api.nvim_get_current_tabpage() and "TabLineSel" or "TabLine", i, i, (name == "" and "empty" or name):gsub("%%", "%%%%"))
  end
  return o .. "%#TabLineFill#%T"
end

-- the name on top of each split, as on blackwall's windows: inverted where the cursor is
function M.name()
  local here = tonumber(vim.g.actual_curwin) == vim.api.nvim_get_current_win()
  return (here and "%#BlackwallLabel#" or "%#BlackwallSlab#") .. " %t" .. (vim.bo.modified and " +" or "") .. " %*"
end

local NAME = "%{%v:lua.require'blackwall'.name()%}"
local function names()
  local wins = vim.tbl_filter(function(win) return vim.api.nvim_win_get_config(win).relative == "" end, vim.api.nvim_tabpage_list_wins(0))
  for _, win in ipairs(wins) do
    local now, want = vim.wo[win].winbar, #wins > 1 and NAME or ""
    if now ~= want and (now == "" or now == NAME) then vim.api.nvim_set_option_value("winbar", want, { scope = "local", win = win }) end
  end
end

-- the git branch, read from the files: no program is started for it
local function branch(buf)
  local root = vim.fs.root(buf, ".git")
  if not root then return nil end
  local dir = root .. "/.git"
  local f = io.open(dir)
  if f and vim.fn.isdirectory(dir) == 0 then dir = vim.fs.joinpath("", (f:read("l") or ""):gsub("^gitdir: ", ""), "") end
  if f then f:close() end
  if not vim.startswith(dir, "/") then dir = root .. "/" .. dir end
  local h = io.open(dir .. "/HEAD")
  if not h then return nil end
  local line = h:read("l") or ""
  h:close()
  return line:match("^ref: refs/heads/(.+)$") or line:sub(1, 7)
end

function M.setup()
  local o = vim.o
  o.termguicolors = true
  o.laststatus = 3
  o.showmode = false
  o.number = true
  o.cursorline = true
  o.signcolumn = "yes"
  o.winborder = "single"
  vim.opt.fillchars:append({ eob = " ", fold = " ", diff = " " })
  o.statusline = "%{%v:lua.require'blackwall'.status()%}"
  o.tabline = "%!v:lua.require'blackwall'.tabs()"
  vim.diagnostic.config({
    severity_sort = true, virtual_text = { prefix = "", spacing = 3 },
    signs = { text = { [vim.diagnostic.severity.ERROR] = "E", [vim.diagnostic.severity.WARN] = "W", [vim.diagnostic.severity.INFO] = "i", [vim.diagnostic.severity.HINT] = "h" } },
  })
  local group = vim.api.nvim_create_augroup("blackwall", {})
  vim.api.nvim_create_autocmd({ "VimEnter", "WinNew", "WinClosed", "BufWinEnter", "TabEnter" }, { group = group, callback = vim.schedule_wrap(names) })
  vim.api.nvim_create_autocmd({ "BufEnter", "BufWritePost", "FocusGained" }, { group = group, callback = function(e) vim.b[e.buf].blackwall_branch = vim.bo[e.buf].buftype == "" and branch(e.buf) or nil end })
  vim.cmd.colorscheme("blackwall")
end

return M
