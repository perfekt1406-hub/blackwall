# tui-desktop

A desktop shell drawn in character cells, for Hyprland, made with Quickshell. Monochrome with red, blue and purple themes.

    tui-desktop on       switch the running session to it
    tui-desktop off      back to the normal desktop

Changes are live only: a restart also brings the normal desktop back. For see-through kitty windows, `kitty.conf` needs these two lines at the end:

    dynamic_background_opacity yes
    include ${XDG_RUNTIME_DIR}/tui-kitty.conf

And so that a config reload (every wallpaper change) keeps the look, at the end of `hyprland.lua`:

    pcall(dofile, (os.getenv("XDG_RUNTIME_DIR") or "/tmp") .. "/tui-hypr.lua")

- `engine/` the character grid, `core/` readings and storage, `bars/` the two lines, `pops/` pop-ups, `lock/` the lock screen, `bin/` the switch.
- Settings, to-dos and pins: `~/.local/state/tui-desktop`. Notes: `~/Notes`, plain text, deleted ones in `~/Notes/.trash`.
- `test/real.sh` runs everything in a private Hyprland with real kitty windows.
- Tests: `sudo test/run.sh $PWD $PWD/test/pops.sh` (also part3, part4, part5, lock, keys, soak) on a hidden screen; `lua test/hypr-test.lua` for the keys.
- The idea of the pop-ups and the scripts it calls for wallpapers come from 43PR's dotfiles (MIT). The code here is new.
