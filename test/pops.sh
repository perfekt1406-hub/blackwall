q tui toggle sound >/dev/null; sleep .6
ok "sound opens" 'has "output"' txt; ok "volume shown" 'txt | grep -q "volume.*40%"' txt; key l; sleep .4; ok "right raises by 5" 'pactl get-sink-volume dummy | grep -q 45%' 'pactl get-sink-volume dummy'
key Enter; sleep .3; ok "enter mutes" 'pactl get-sink-mute dummy | grep -q yes'; key Enter; sleep .3; ok "enter unmutes" 'pactl get-sink-mute dummy | grep -q no'
for i in 1 2 3 4 5 6 7 8 9 10 11 12 13; do q test key l; done; sleep .3; ok "never above 100" 'pactl get-sink-volume dummy | grep -q "100%"' 'pactl get-sink-volume dummy'; pactl set-sink-volume dummy 40%; sleep .4; ok "follows changes from outside" 'txt | grep -q "volume.*40%"' txt
pw-play --volume 0 /dev/zero >/dev/null 2>&1 & 
grim $T/sound.png
key Tab; sleep .3; ok "tab goes to the battery" '[ "$(q test mode)" = battery ]' 'q test mode'; ok "battery charge" 'has "charge"' txt; grim $T/battery.png
key Tab; sleep .3; ok "jobs next" '[ "$(q test mode)" = jobs ]'; key Tab; key Tab; sleep .8; ok "then wi-fi" '[ "$(q test mode)" = wifi ]' 'q test mode'; ok "wi-fi switch" 'txt | grep -q "wi-fi .* on "' 'txt | head -3'; q test log >/dev/null; key Enter; ok "wi-fi off is asked for once" '[ "$(q test log)" = "wifi off" ]' 'q test log'
key Tab; sleep .3; ok "bluetooth" '[ "$(q test mode)" = bluetooth ] && has bluetooth' txt; q test log >/dev/null; key Enter; ok "bluetooth switch" 'q test log | grep -qE "^bt (on|off)$"'
key Escape; sleep .2; ok "escape closes" '[ -z "$(q test mode)" ]' 'q test mode'
q tui toggle tray >/dev/null; sleep .3; ok "empty tray says so" 'has "Nothing in the tray"' txt
q tui toggle tray >/dev/null; sleep .2; ok "second time closes" '[ -z "$(q test mode)" ]'
q tui toggle top >/dev/null; sleep 2.6; ok "top programs measured" 'txt | grep -qE "[0-9.]+%.*[0-9]M"' txt; grim $T/top.png; key x; ok "one x stops nothing" '! q test log | grep -q TERM'; first=$(txt | sed -n 3p | cut -c5-24)
key Tab; sleep .3; ok "by memory" 'has "by memory"' txt; for i in 1 2 3 4 5 6 7 8 9; do key x j; done; ok "x then moving on stops nothing" '! q test log | grep -q TERM'
q tui toggle power >/dev/null; sleep .3; ok "power list" 'has "shut down"' txt; grim $T/power.png; q test log >/dev/null; key k Enter; ok "shut down asks" 'has "enter again" && ! q test log | grep -q poweroff' txt; key j; ok "moving away forgets it" '! has "enter again"'; key k Enter Enter; sleep .2; ok "twice does it, once" '[ "$(q test log)" = "run systemctl poweroff" ]' 'q test log'
ok "closed after" '[ -z "$(q test mode)" ]'; q tui toggle power >/dev/null; q test log >/dev/null; q test click 1 30 >/dev/null; sleep .2; ok "click beside closes" '[ -z "$(q test mode)" ]' 'q test mode'; ok "and does nothing" '[ -z "$(q test log)" ]'
ok "unknown pop-up" 'q tui toggle nope | grep -q "no such"' 'q tui toggle nope'
q tui theme purple; pactl set-sink-volume dummy 65%; sleep .7; grim $T/osd.png; q tui theme nope; sleep .3; q tui theme mono; sleep .3; ok "alive" '[ -n "$(q tui toggle sound)" ]'; q tui close
ps -o rss=,time= -p $QS
