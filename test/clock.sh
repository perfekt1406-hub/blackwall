notify-send -a Telegram "Anna" "are you there?"
q tui toggle calendar >/dev/null; key a; q test type "11:45pm call the workshop"; key Enter; sleep .3; ok "a plan in 12 hours" 'has "11:45 pm"' txt; grim $T/k1.png; key Escape
q tui toggle weather >/dev/null; sleep .5; ok "sun times" 'txt | grep -qE "sun [0-9]+:[0-9]+ am to [0-9]+:[0-9]+ pm"' txt; grim $T/k2.png; key Escape
q tui toggle notices >/dev/null; sleep .3; ok "time of a notification" 'txt | grep -qE "there\?.* [0-9]+:[0-9]+ [ap]m"' txt; key Escape; q tui toggle side >/dev/null; sleep 7; grim $T/k3.png; q tui lock; sleep 1; grim $T/k4.png || true
