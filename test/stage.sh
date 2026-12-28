#!/bin/bash
# The hidden screen: sway without a display, its own sound server with a dummy output, its own message bus.
# As user, through test/run.sh. Runs the shell in $1, then the script $2 with everything set up.
T=/tmp/tuistage; cd $T; export XDG_RUNTIME_DIR=$T/run HOME=$T/home XDG_STATE_HOME=$T/state XDG_CONFIG_HOME=$T/home/.config XDG_CACHE_HOME=$T/cache PATH=/tmp/swayroot/usr/bin:/usr/local/bin:/usr/bin LD_LIBRARY_PATH=/tmp/swayroot/usr/lib QT_QPA_PLATFORM=wayland QT_FORCE_STDERR_LOGGING=1
unset WAYLAND_DISPLAY DISPLAY HYPRLAND_INSTANCE_SIGNATURE
mkdir -p run home/.config/wireplumber/wireplumber.conf.d state cache; chmod 700 run
printf 'wireplumber.profiles = { main = { hardware.audio = disabled, hardware.bluetooth = disabled, hardware.video-capture = disabled } }\n' > home/.config/wireplumber/wireplumber.conf.d/10.conf
{ pipewire & sleep .5; wireplumber & pipewire-pulse & } >/dev/null 2>&1; sleep 1.5
pactl load-module module-null-sink sink_name=dummy >/dev/null; sleep 1; pactl set-default-sink dummy; pactl set-sink-volume dummy 40%
echo "output HEADLESS-1 resolution ${SIZE:-1920x1200} bg ${BG:-#3a4048} solid_color" > sway.conf
WLR_BACKENDS=headless WLR_LIBINPUT_NO_DEVICES=1 WLR_RENDERER=pixman sway -c sway.conf >sway.log 2>&1 & sleep 2
export WAYLAND_DISPLAY=$(cd run; ls -d wayland-? | head -1)
ln -sfn /run/user/$(id -u)/systemd run/systemd
mkdir -p pam; printf "#!/bin/sh\nread -r p; [ \"\$p\" = \"Right!ä\" ]\n" > pam/check; chmod 755 pam/check; echo "auth required pam_exec.so quiet expose_authtok $T/pam/check" > pam/hyprlock; export TUI_PAM=$T/pam TUI_WEATHER=$1/test/weather.json TUI_BUSY_MS=6000 TUI_WINS=$T/wins.json; cp $1/test/wins.json wins.json
qs -p "$1" >qs.log 2>&1 & QS=$!; sleep 4
kill -0 $QS 2>/dev/null && qs -p "$1" ipc show >/dev/null 2>&1 || { echo "THE SHELL DID NOT START"; grep -a ERROR qs.log; exit 1; }
. "${2%/*}/lib.sh" "$1"; . "$2"; sum
kill $QS 2>/dev/null; sleep .3
grep -aE 'WARN|ERROR|rror:|TypeError|ReferenceError' qs.log | grep -v 'built against Qt' | sed 's/\x1b\[[0-9;]*m//g' | sort | uniq -c | head -30
