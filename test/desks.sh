# desktops 4 and 5 filled with made-up content (run by real.sh: SCRIPT=desks.sh); pictures 4.png and 5.png
pkill -f test/back; BACK=$(jq -r .wall /home/user/.local/state/blackwall/settings.json) qs -p $SRC/test/back >/dev/null 2>&1 &
kill $K $Q; sleep .5; mkdir -p home/Notes state/blackwall; n=0
note() { printf '%b' "$2" > "home/Notes/$1.md"; n=$((n + 1)); touch -d "-$n day" "home/Notes/$1.md"; }
note trip '# Trip north\n\nNight train leaves at 9:40 pm, platform 4.\nSeats 61 and 62, carriage 7.\n\n## Pack\n\n- [x] passports\n- [x] chargers\n- [ ] warm socks\n- [ ] book for the train\n- [ ] film for the camera\n\n## Ask Sam\n\nDoes the cabin have a kettle?\nWho feeds the cat until Sunday?\n'
note ideas '# Ideas\n\nA clock that only shows the hour.\n'; note bread '# Bread\n\n500 g flour, 350 g water, 10 g salt.\n'; note reading '# Reading list\n\n- Invisible Cities\n'; note desk '# Desk\n\nOak, 160 x 80.\n'
D=$(date +%F); D1=$(date -d "+1 day" +%F); D3=$(date -d "+3 day" +%F)
echo "{\"days\":{\"$D\":[{\"t\":\"09:30\",\"s\":\"call the dentist\",\"done\":true,\"rung\":true},{\"t\":\"14:00\",\"s\":\"send the slides to Sam\",\"done\":true,\"rung\":true},{\"t\":\"23:50\",\"s\":\"pack the camera\",\"done\":false,\"rung\":false},{\"t\":\"\",\"s\":\"water the plants\",\"done\":false,\"rung\":false}],\"$D1\":[{\"t\":\"08:15\",\"s\":\"pick up the tickets\",\"done\":false,\"rung\":false}],\"$D3\":[{\"t\":\"21:40\",\"s\":\"night train\",\"done\":false,\"rung\":false}]}}" > state/blackwall/plans.json
eval "$(sed -n 2,4p $SRC/test/days.sh)"
magick -size 600x600 gradient:"#0b0b0b-#8a8a8a" -fill "#f2f2f2" -draw "circle 410,190 410,95" -fill "#141414" -draw "polygon 0,600 0,430 170,300 300,420 430,330 600,460 600,600" -fill "#4c4c4c" -draw "polygon 0,600 0,520 240,440 600,560 600,600" -stroke "#ffffff" -strokewidth 7 -draw "line 60,600 300,430" -draw "line 180,600 306,430" cover.png
COVER=file://$T/cover.png python3 -I $SRC/test/player.py & M=$!
qs -p $SRC >qs.log 2>&1 & Q=$!; sleep 4; q test fill
for w in 5 4; do hyprctl dispatch "hl.dsp.focus({ workspace = $w })" >/dev/null; sleep 1.2; q test fill; sleep .4; grim $w.png; done; [ -n "$MORE" ] && . $SRC/test/$MORE
kill $M; q tui theme purple; hyprctl dispatch "hl.dsp.focus({ workspace = 5 })" >/dev/null; sleep 1.5; grim 5b.png; q tui theme red; hyprctl dispatch "hl.dsp.focus({ workspace = 4 })" >/dev/null; sleep 1.5; grim 4b.png
