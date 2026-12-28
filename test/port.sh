BACK=/home/user/.cache/tui-look/w/$(jq -r '.[0]' /home/user/.cache/tui-look/w/list.json) qs -p $SRC/test/back >/dev/null 2>&1 & sleep 2.5
# is a pop-up really on the screen: the middle of the picture must differ from the one before it
same() { [ "$(magick $1 -crop 900x500+500+350 +repage -format %# info:)" = "$(magick $2 -crop 900x500+500+350 +repage -format %# info:)" ]; }
q tui toggle run >/dev/null; q test type fi; sleep .5; ok "typing is not in the box" '! has ":fi"' txt; key Escape
sleep .5; grim $T/a.png
for i in 5 10 20; do q tui toggle settings >/dev/null; sleep $(awk "BEGIN{print $i/10}"); grim $T/d$i.png; ok "settings has its text" 'has "glass darkness"' txt; ok "settings on the screen after $i tenths" "[ $i = 5 ] || ! same a.png d$i.png"; key Escape; sleep .6; done
notify-send -a Telegram "Anna" "are you there?"; sleep .4; q tui toggle side >/dev/null; sleep 1; ok "side panel" 'q test sideText | grep -q "are you there" && q test sideText | grep -q "do not disturb"' 'q test sideText'; grim $T/c.png; q tui toggle side >/dev/null; sleep .2; ok "side panel closes" '[ -z "$(q test sideText)" ]'
echo '{"ws":1,"active":"","windows":[]}' > wins.json; sleep .8; grim $T/e.png
