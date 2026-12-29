# the Neovim skin in a real kitty over the glass (run by real.sh: SCRIPT=nvim.sh)
kill $K; mkdir -p home/w; cp $SRC/core/Parse.js $SRC/nvim/lua/blackwall.lua $SRC/README.md home/w/
echo "vim.opt.rtp:prepend('$SRC/nvim'); require('blackwall').setup()" > init.lua
(cd home/w; exec kitty nvim -n -u $T/init.lua --listen $T/nv.sock Parse.js >>$T/kitty.log 2>&1) & sleep 2.5
v() { nvim --server $T/nv.sock --remote-expr "$1" >/dev/null; }; l() { v "luaeval('$1')"; }; s() { nvim --server $T/nv.sock --remote-send "$1"; sleep .4; }
grim nv1.png
l 'vim.diagnostic.set(vim.api.nvim_create_namespace("t"), 0, {{lnum=7,col=4,end_col=12,message="value is never used",severity=2},{lnum=10,col=2,end_col=9,message="missing return value",severity=1}})'
s '12GzzVjj'; sleep .3; grim nv2.png; s '<Esc>:vsplit blackwall.lua<CR>:split README.md<CR>'; s '/blackwall<CR>'; sleep .3; grim nv3.png
s ':only<CR>:e blackwall.lua<CR>40Go'; s 'local p = pa<C-n>'; sleep .3; grim nv4.png
s '<Esc>u:lua vim.lsp.util.open_floating_preview({"M.groups(theme)", "", "All highlight groups of one theme."}, "markdown", {border="single", title=" groups "})<CR>'; sleep .3; grim nv5.png
for t in purple red; do q tui theme $t >/dev/null 2>&1 || q tui nextTheme >/dev/null; sleep 1.2; done; echo "theme now: $(jq -r .theme $T/state/blackwall/settings.json), Neovim: $(nvim --server $T/nv.sock --remote-expr 'luaeval("require([[blackwall]]).theme")')"; s ':tabnew README.md<CR>:tabprev<CR>'; grim nv6.png
echo "messages: $(nvim --server $T/nv.sock --remote-expr 'v:errmsg')"; true
