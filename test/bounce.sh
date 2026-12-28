# the clock of an empty desktop bounces after a while without input (6 seconds here, 3 minutes for real)
echo '{"ws":1,"active":"","windows":[]}' > $T/wins.json; kill $QS; sleep .5; TUI_IDLE=6 qs -p $SRC >>qs.log 2>&1 & QS=$!; sleep 2.5
c() { q test clock; }; ticks() { awk '{print $14 + $15}' /proc/$QS/stat; }; use() { local a=$(ticks); sleep 3; echo "cpu $1: $(( ($(ticks) - a) * 100 / 3 / $(getconf CLK_TCK) )) % of a core"; }
ok "at its place first" '[ "$(c)" = "home 16 960" ]' c; grim $T/b0.png; use "standing still"
for i in $(seq 14); do case $(c) in away*) break ;; esac; sleep .4; done; ok "goes off when nothing is pressed" 'c | grep -q ^away' c; use bouncing
L=; for i in $(seq 24); do L="$L$(c)
"; [ $i = 8 ] && grim $T/b1.png; sleep .5; done; grim $T/b2.png; echo "path: $(echo "$L" | awk 'NF{printf "%s,%s ", $2, $3}')"
ok "stays between the lines" '! echo "$L" | awk "NF && (\$2 < 0 || \$2 > 1584 || \$3 < 20 || \$3 > 980) {print \"out\"}" | grep -q out'
wtype -k Shift_L; sleep 1; ok "a key brings it home" '[ "$(c)" = "home 16 960" ]' c
sleep 6.5; ok "goes again" 'c | grep -q ^away' c; cp $SRC/test/wins.json $T/wins.json; sleep .7; ok "gone with a window" 'c | grep -q "^hidden 16 960"' c
