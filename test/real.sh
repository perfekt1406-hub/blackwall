#!/bin/bash
# As root in the VM: the whole thing in a private Hyprland (inside the hidden sway, drawn by the GPU), with real kitty windows.
# real.sh SRCDIR   pictures in /tmp/tuireal; SCRIPT=float.sh runs that one instead of the usual pictures; MEM=800 for a smaller limit
if [ "$2" != inside ]; then
  A=$(awk '/MemAvailable/{print int($2/1024)}' /proc/meminfo); M=${MEM:-1700}; [ $A -lt $((M + 300)) ] && { echo "too little memory free: $A MB, not testing"; exit 3; }
  rm -rf /tmp/tuireal; mkdir /tmp/tuireal; chown -R user:user /tmp/tuireal "$1"
  exec systemd-run --quiet --wait --pipe --collect --uid=user --gid=user -p CPUQuota=100% -p MemoryMax=${M}M -p MemorySwapMax=0 -p Nice=19 -p CPUWeight=1 -p RuntimeMaxSec=70 -E TUI_TEST=1 -E SCRIPT="$SCRIPT" dbus-run-session -- bash -c "bash \"$0\" \"$1\" inside" 2>/tmp/tuireal/err
fi
SRC=$1; T=/tmp/tuireal; cd $T; export XDG_RUNTIME_DIR=$T/run HOME=$T/home XDG_STATE_HOME=$T/state XDG_CONFIG_HOME=$T/home/.config XDG_CACHE_HOME=$T/cache QT_QPA_PLATFORM=wayland QT_FORCE_STDERR_LOGGING=1 TUI_WEATHER=$SRC/test/weather.json
unset WAYLAND_DISPLAY DISPLAY HYPRLAND_INSTANCE_SIGNATURE; mkdir -p run home/.config/kitty state cache; chmod 700 run
printf 'output HEADLESS-1 resolution 1920x1200\ndefault_border none\n' > sway.conf
# sway offers xdg_wm_base 5, Hyprland as a guest wants 6; wlroots can do 6
printf "%s\n" "#define _GNU_SOURCE" "#include <dlfcn.h>" "void *wlr_xdg_shell_create(void *d, unsigned v) { void *(*f)(void *, unsigned) = dlsym(RTLD_NEXT, \"wlr_xdg_shell_create\"); return f(d, 6); }" > six.c; gcc -shared -fPIC -o six.so six.c || exit 1
LD_PRELOAD=$T/six.so LD_LIBRARY_PATH=/tmp/swayroot/usr/lib WLR_BACKENDS=headless WLR_LIBINPUT_NO_DEVICES=1 WLR_RENDERER=gles2 WLR_RENDER_DRM_DEVICE=/dev/dri/renderD128 /tmp/swayroot/usr/bin/sway -c sway.conf >sway.log 2>&1 & sleep 2
W=$(cd run; ls -d wayland-? 2>/dev/null | head -1); [ -n "$W" ] || { echo "sway did not start"; tail -5 sway.log; exit 1; }
cp /home/user/.config/kitty/kitty.conf home/.config/kitty/kitty.conf; cp /home/user/.config/kitty/matugen.conf home/.config/kitty/
cat > hypr.lua <<L
hl.monitor({ output = "", mode = "1920x1200", position = "0x0", scale = 1 })
hl.config({ misc = { disable_hyprland_logo = true, disable_splash_rendering = true, force_default_wallpaper = 0 }, ecosystem = { no_update_news = true, no_donation_nag = true }, general = { border_size = 1, gaps_in = 4, gaps_out = 8 }, decoration = { rounding = 8 } })
hl.window_rule({ match = { class = ".*" }, opacity = "1.0 override" })
L
WAYLAND_DISPLAY=$W Hyprland -c $T/hypr.lua >hypr.log 2>&1 & HP=$!; sleep 4
export HYPRLAND_INSTANCE_SIGNATURE=$(ls run/hypr 2>/dev/null | head -1); export WAYLAND_DISPLAY=$(cd run; ls -d wayland-? | grep -v "^$W$" | head -1)
[ -n "$HYPRLAND_INSTANCE_SIGNATURE" ] && [ -n "$WAYLAND_DISPLAY" ] || { echo "Hyprland did not start"; grep -aE 'ERR|CRIT' hypr.log run/hypr/*/hyprland.log | tail -8; exit 1; }
BACK=/home/user/.cache/tui-look/w/$(jq -r '.[0]' /home/user/.cache/tui-look/w/list.json) qs -p $SRC/test/back >/dev/null 2>&1 &
kitty --class kitty sh -c 'ls -la /usr/share/hypr; sleep 60' >kitty.log 2>&1 & K=$!; sleep 3; grim before.png        # opened before the switch
hyprctl eval "DIR=\"$SRC\"; dofile(DIR .. \"/bin/hypr.lua\")"
sed -n "/^TERMCONF=/p;/^term()/p" $SRC/bin/blackwall > term.sh; (DIR=$SRC; pkill() { kill -USR1 $K; }; . ./term.sh; term on)
qs -p $SRC >qs.log 2>&1 & Q=$!; sleep 4; . $SRC/test/lib.sh $SRC
[ -n "$SCRIPT" ] && { . "$SRC/test/$SCRIPT"; kill $Q $HP; exit; }
grim one.png; kitty sh -c 'cat /etc/os-release; sleep 60' >>kitty.log 2>&1 & sleep 2; kitty sh -c 'uname -a; sleep 60' >>kitty.log 2>&1 & sleep 2.5; grim three.png
hyprctl clients -j | jq -r '.[] | "\(.class) \(.at) \(.size)"'; hyprctl monitors -j | jq -r '.[] | "\(.width)x\(.height) reserved \(.reserved)"'
q tui toggle side >/dev/null; sleep 1.5; grim side.png; q tui toggle side >/dev/null; q tui toggle settings >/dev/null; sleep 1.2; grim settings.png
q tui close >/dev/null; kill $Q; sleep .5; mkdir -p $T/state/blackwall; echo "{\"theme\":\"red\"}" > $T/state/blackwall/settings.json; env -u TUI_TEST qs -p $SRC >qs2.log 2>&1 & Q=$!; sleep 4; grim red.png; magick red.png -crop 1920x40+0+1160 +repage -negate -resize 200% t.png; tesseract t.png - 2>/dev/null | grep -q " sh " && echo "title right after the start: ok" || echo "FAIL no title right after the start"; grep -E "^(fore|back|curs)" run/blackwall-kitty.conf
kill $Q; hyprctl configerrors | head; grep -aE 'WARN|ERROR|rror:' qs.log | grep -v 'built against Qt' | sort | uniq -c | head; cat kitty.log | head -5; kill $HP
