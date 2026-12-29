# blackwall

A desktop shell for Hyprland drawn entirely in text, in the style of btop, Vim and old trading terminals. The bars, launcher, notifications, settings and lock screen all sit on one grid of 8 x 20 pixel characters. It is built with Quickshell.

![The blackwall desktop in black and white: status lines at the top and bottom, a large clock, the settings window and the side panel with notifications, a calendar and to-dos](docs/desktop.png)

You turn it on inside a running Hyprland session and off again the same way. It does not edit your configuration, and it only starts at login if you set that up. Otherwise logging out also brings back the desktop you had.

It was written for one Arch Linux laptop, and that is where it is used. If you want a shell for another compositor, or one with plugins and a theme editor, this is not it.

## Install

You need a working Hyprland that uses the Lua configuration (`hyprland.lua`). blackwall sets its keys and window rules through it, so it does not run with a `hyprland.conf`. The versions in use are Hyprland 0.57.2, Quickshell 0.3.2 and kitty 0.51.1. Others are untested.

```sh
sudo pacman -S --needed quickshell hyprlock kitty ttf-iosevka-nerd papirus-icon-theme networkmanager brightnessctl curl
git clone https://github.com/perfekt1406-hub/blackwall.git ~/blackwall
sudo ln -s ~/blackwall/bin/blackwall /usr/local/bin/blackwall
```

Two of your own files need a small addition. Both do nothing while blackwall is off.

At the end of `~/.config/kitty/kitty.conf`, for the see-through terminals:

```conf
dynamic_background_opacity yes
include ${XDG_RUNTIME_DIR}/blackwall-kitty.conf
```

At the end of `~/.config/hypr/hyprland.lua`, so that the look survives a reload of the configuration:

```lua
pcall(dofile, (os.getenv("XDG_RUNTIME_DIR") or "/tmp") .. "/blackwall-hypr.lua")
```

If you run Waybar, mako, dunst or another bar or notification daemon, stop it first. A running Quickshell shell is stopped for you. Then open a terminal in your Hyprland session:

```sh
blackwall on
```

After a few seconds the status lines appear and the terminal prints `On. Back with: blackwall off`. If the shell does not come up, the command goes back to your old desktop and names the log file to read. Kitty windows that were open before you changed `kitty.conf` stay opaque until you reopen them.

To have it at every login, run `blackwall login on` and add this to `hyprland.lua`:

```lua
hl.on("hyprland.start", function() hl.exec_cmd("blackwall login") end)
```

If you already start another shell there, put it behind blackwall, as in `hl.exec_cmd("blackwall login || waybar")`. It then runs when blackwall cannot start, and after `blackwall login off`.

To update, run `git pull` in `~/blackwall`, then `blackwall off` and `blackwall on`. To remove it, turn it off, take the added lines out again, and delete the link and the folder.

## Keys

The last column is the name for changing the key, described below the table.

| Key | Opens | Name |
| --- | --- | --- |
| `Super` + `D` | Launcher, which is also a calculator | `kb_launcher` |
| `Super` + `S` | Side panel | `kb_sidepanel` |
| `Super` + `N` | Notes | |
| `Super` + `C` | Calendar and to-dos | `kb_todo` |
| `Super` + `V` | Clipboard history | `kb_clipboard` |
| `Super` + `I` | Settings | `kb_settings` |
| `Super` + `W` | Wallpapers from `~/Pictures/Wallpapers` | `kb_wallpapers` |
| `Super` + `.` | Next theme: black and white, red, blue, purple | `kb_theme` |
| `Super` + `R` | Screen recording | `kb_record` |
| `Super` + `Tab` | Lock screen | `kb_lock` |
| `Super` + `` ` `` (backtick) | Power menu | `kb_power` |
| `Delete` | Screenshot of the screen | `kb_shot` |
| `Shift` + `Delete` | Screenshot of an area, with drawing and text recognition | `kb_shot_area` |

`Delete` is taken everywhere, so it no longer deletes text while blackwall is on. If you use it for that, change it. Create `~/.config/quickshell/state/binds.lua` with the names you want to change, then turn blackwall off and on:

```lua
kb_shot = "Print"
kb_shot_area = "SHIFT + Print"
kb_launcher = "SPACE"
```

The path comes from the shell that blackwall replaced on the author's laptop. For keys that go with `Super`, give only the other key.

Everything on the two status lines can be clicked. Click the weather to open the forecast, then scroll to go through the days, from two weeks back to two weeks ahead.

![The weather window in the purple theme, with graphs of the temperature and the chance of rain over the day](docs/purple.png)

## Optional programs

Each of these adds one feature. The rest works without them.

| Feature | Arch packages |
| --- | --- |
| Clipboard history | `cliphist` and `wl-clipboard` |
| Screenshots, saved in `~/Pictures/Screenshots` | `grim`, `imagemagick` and `wl-clipboard` |
| Text from a screenshot | `tesseract` and `tesseract-data-eng` |
| Screen recording | `gpu-screen-recorder` |
| Load and temperature of an NVIDIA card in the top bar | `nvidia-utils` |
| Changing the wallpaper | `awww` |

The clipboard history and the wallpaper need a program that keeps running. Start both from `hyprland.lua`:

```lua
hl.exec_cmd("wl-paste --watch cliphist store")
hl.exec_cmd("awww-daemon")
```

## Spinning logo in new terminals

The `fetch/` folder is optional and works without the rest of blackwall. Every new kitty window starts with the Arch logo turning in 3D beside the output of fastfetch. kitty plays it as an animation, so it goes on while you type and scrolls away with the text. You need zsh, kitty and fastfetch. Add this to the end of `~/.zshrc`:

```sh
source ~/blackwall/fetch/fetch.zsh
```

For the boxes around the text, copy `fastfetch.jsonc` to `~/.config/fastfetch/config.jsonc`. This replaces your own fastfetch configuration.

The animation is a recording of [fetch](https://github.com/areofyl/fetch). To run that program itself, with another logo or spin (`fetch --logo debian --rotate-z`), build it with its small patch: `cd ~/blackwall/fetch && makepkg -si`. It runs until you press a key. `spin.py` makes the recording again, for example after you change its size or speed.

## Neovim

The `nvim/` folder is optional too. It gives Neovim the look of the desktop: the background stays see-through, code is told apart by brightness, bold and italics instead of colours, the status line and tabs look like blackwall's bottom line, and split windows get a name label. When you change the theme in blackwall, open Neovim windows change with it. It uses no plugins and was written for Neovim 0.12.

Add this to `~/.config/nvim/init.lua`:

```lua
vim.opt.rtp:prepend(vim.fn.expand("~/blackwall/nvim"))
require("blackwall").setup()
```

`setup()` also turns on line numbers, the highlighted cursor line and a thin border around pop-ups. For the colours alone, replace the second line with `vim.cmd.colorscheme("blackwall")`.

## What will surprise you

- Workspaces 4 and 5 belong to the shell. The first shows system readings, the second notes, weather, calendar and music. A window opened there goes to the last other workspace you used. You can switch this off in the settings, under "look".
- A new window always splits the tile in the bottom right corner of the screen.
- A window started by a program in a terminal does not take the keyboard away from that terminal.
- The lock screen checks your password through `/etc/pam.d/hyprlock`, which comes with the `hyprlock` package. Without that file it accepts no password at all, so check that it is there before you lock for the first time.
- The "updates" page in the settings only counts pacman packages. Its advice is for the author's own machine.

## Your data

Settings, to-dos and pinned clips are in `~/.local/state/blackwall`. Notes are plain text files in `~/Notes`, and deleted ones go to `~/Notes/.trash`.

For the weather, blackwall asks [ip-api.com](https://ip-api.com) where your internet address is, over plain HTTP, and sends that position to [Open-Meteo](https://open-meteo.com). Set a city in the settings and it stops using your address. To notice a dead connection, it also requests a small page from Cloudflare or Google.

## Working on it

`engine/` is the character grid, `core/` reads the system and stores data, `bars/`, `pops/`, `desk/` and `lock/` are the parts you see. Quickshell reloads the shell when you save a file, but a newly added QML file needs a restart.

```sh
QT_FORCE_STDERR_LOGGING=1 QT_QPA_PLATFORM=offscreen /usr/lib/qt6/bin/qml test/unit.qml
```

This ends with `all 99 pass`. The other scripts in `test/` press keys and read the screen in a hidden Sway session:

```sh
sudo test/run.sh "$PWD" "$PWD/test/pops.sh"
```

For now they only work for an account named `user`. They need root to run with a CPU and memory limit, and the first run downloads Sway to `/tmp` without installing it.

## Credits

The idea for the pop-ups comes from [43PR's dotfiles](https://github.com/43PR/dotfiles), and the code here is new. One file is theirs: `fetch/fastfetch.jsonc` is their fastfetch configuration with a different logo. If you use those dotfiles, the wallpaper window calls their script, which also adjusts the colours of other programs.

## License

[MIT](LICENSE). The patch in `fetch/` changes the work of areofyl and stays under the [ISC license](fetch/LICENSE) of that project. `fetch/fastfetch.jsonc` is under the [MIT license of 43PR](fetch/LICENSE-43PR).
