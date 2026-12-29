# --------------------------------------------------
# fetch: the spinning logo next to fastfetch's lines
# --------------------------------------------------

# In kitty the logo is an animation that kitty plays by itself (arch.kitty, made by spin.py): it goes on while you type.
# With options, or in another terminal, the program fetch runs instead, until a key is pressed.
FETCH_LOGO=${FETCH_LOGO:-${${(%):-%x}:A:h}/arch.kitty}
fetch() {
    if (( $# )) || [[ $TERM != xterm-kitty || ! -r $FETCH_LOGO ]]; then
        command fetch --no-color --info <(command fastfetch --logo none --pipe false 2>/dev/null) "$@"
    elif (( COLUMNS < 90 )); then command fastfetch --logo none      # too narrow for both
    else command fastfetch --logo-type raw --logo "$FETCH_LOGO" --logo-width 34 --logo-height 19 --logo-padding-top 2 --logo-padding-left 2 --logo-padding-right 4; fi
}

# In every new kitty window
if [[ -o interactive && -t 0 && -t 1 && -z $ZSH_EXECUTION_STRING && $(</proc/$PPID/comm) == kitty ]]; then fetch; fi
