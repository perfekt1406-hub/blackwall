# real key presses through the compositor, not the test's own way in
(wtype -s 20000 -k Shift_L &); sleep .4; q tui toggle note >/dev/null; sleep .6
wtype -s 200 "Real keys: ä ß @ # [x]" -k Return -s 100 "two" -k BackSpace -s 100; sleep .4; ok "typing" 'has "# Real keys: ä ß @ # [x]" && has " tw"' txt
wtype -s 200 -M ctrl -k n -m ctrl -s 200 "second" -s 200; sleep .3; ok "ctrl n" 'has "# second"' txt; wtype -s 200 -k Escape -s 100; sleep .5; ok "escape closes" '[ -z "$(q test mode)" ]' 'q test mode'; ok "both saved" '[ $(ls $HOME/Notes/*.md | wc -l) = 2 ]' 'ls $HOME/Notes'
q tui toggle power >/dev/null; sleep .5; q test log >/dev/null; wtype -s 200 -k Down -k Return -s 100; sleep .3; ok "arrow and enter" '[ "$(q test log)" = "run systemctl suspend" ]' 'q test log'
q tui toggle run >/dev/null; sleep .4; wtype -s 200 "5 km in mi" -s 100; sleep .3; ok "launcher sum" 'has "3.106855961 mi"' txt; wtype -s 200 -k Escape -s 100; sleep .3
for i in $(seq 1 25); do q tui toggle calendar >/dev/null; q tui toggle sound >/dev/null; q tui toggle run >/dev/null; q tui close; done; ok "100 quick switches later it is alive" 'q tui toggle note >/dev/null; has "saved"' txt; q tui close; ps -o rss=,time= -p $QS
