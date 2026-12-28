# the pictures of the README: made-up data over a generated background, saved as $T/desktop.png and $T/theme.png
magick -size 1920x1200 -seed 7 plasma:grey20-grey45 -blur 0x60 -colorspace Gray $T/back.png; BACK=$T/back.png qs -p $SRC/test/back >/dev/null 2>&1 & sleep 3
jq '.clients = [] | .windows = []' $SRC/test/wins.json > $T/wins.json; kill $QS; sleep .5; qs -p $SRC >>qs.log 2>&1 & QS=$!; sleep 4
q tui toggle calendar >/dev/null; for t in "9am call the workshop" "2pm pick up the frame" "6:30pm dinner with Anna"; do key a; q test type "$t"; key Enter; done; key Escape
notify-send -a Mail "Print shop" "Your order is ready"; notify-send -a Telegram "Anna" "are you there?"; sleep 7.5
q tui toggle side >/dev/null; q tui toggle settings >/dev/null; sleep 1; ok "side panel and settings" 'has "glass darkness"' txt; grim $T/desktop.png; key Escape; q tui toggle side >/dev/null; q tui theme purple; q tui toggle weather >/dev/null; sleep 1; grim $T/theme.png
