# --------------------------------------------------
# fetch: the spinning logo next to fastfetch's lines
# --------------------------------------------------

# fastfetch (its config.jsonc) runs from here and not from inside fetch, so that it finds this shell and terminal
fetch() { command fetch --no-color --info <(command fastfetch --logo none --pipe false 2>/dev/null) "$@" }

# In every new kitty window, until a key is pressed
if [[ -o interactive && -t 0 && -t 1 && -z $ZSH_EXECUTION_STRING && $(</proc/$PPID/comm) == kitty ]]; then fetch; fi
