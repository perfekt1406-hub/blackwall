#!/bin/bash
# "blackwall login" with stand-ins for every program it calls: bash test/login.sh (as a normal user, touches only a temporary folder)
SRC=$(dirname "$(dirname "$(readlink -f "$0")")"); T=$(mktemp -d); mkdir -p $T/bin $T/run $T/home; sleep 60 & FAKE=$!
trap 'kill $FAKE 2>/dev/null; rm -rf "$T"' EXIT
s() { { echo '#!/bin/bash'; echo "T=$T FAKE=$FAKE"; cat; } > $T/bin/$1; chmod 755 $T/bin/$1; }
s systemctl <<'S'
case "$*" in *is-active*) [ -e $T/up ] ;; *stop*) [ -e $T/up ] && echo stopped >> $T/log; rm -f $T/up ;; esac
S
s systemd-run <<'S'
echo "unit started" >> $T/log; [ -e $T/norun ] && exit 1; [ -e $T/broken ] || touch $T/up
S
s qs <<'S'
case "$*" in *"ipc show"*) [ -e $T/up ] ;; list*) ;; "") echo "normal shell from hyprland.lua" >> $T/log ;; esac
S
s hyprctl <<'S'
case "$*" in dispatch*) echo "normal shell brought back" >> $T/log; touch $T/old ;; esac
S
s pgrep <<'S'
[ -e $T/old ] && echo $FAKE
S
s pkill </dev/null; s notify-send </dev/null
export PATH=$T/bin:/usr/bin:/bin HOME=$T/home XDG_RUNTIME_DIR=$T/run HYPRLAND_INSTANCE_SIGNATURE=x WAIT=2; BAD=0; N=0
start() { rm -f $T/log $T/old; sh -c "\"$SRC/bin/blackwall\" login || QS_ICON_THEME=Papirus qs" >/dev/null 2>&1; got=$(paste -sd, $T/log 2>/dev/null); }      # the line in hyprland.lua
ok() { N=$((N+1)); [ "$2" = "$3" ] || { BAD=$((BAD+1)); echo "FAIL $1: wanted '$2', got '$3'"; }; }
start; ok "not set: the normal shell" "normal shell from hyprland.lua" "$got"
"$SRC/bin/blackwall" login on >/dev/null; start; ok "set: blackwall alone" "unit started" "$got"
start; ok "a leftover of the last session is stopped first" "stopped,unit started" "$got"
rm -f $T/up; touch $T/broken; start; ok "blackwall does not come up: one normal shell" "unit started,normal shell brought back" "$got"; rm $T/broken
touch $T/norun; start; ok "the unit cannot start: one normal shell" "unit started,normal shell from hyprland.lua" "$got"; rm $T/norun
"$SRC/bin/blackwall" login off >/dev/null; start; ok "off again: the normal shell" "normal shell from hyprland.lua" "$got"
rm -f $T/log; sh -c "blackwall login || qs" 2>/dev/null; ok "blackwall is not installed: the normal shell" "normal shell from hyprland.lua" "$(paste -sd, $T/log)"
[ $BAD = 0 ] && echo "all $N login checks pass" || { echo "$BAD of $N FAILED"; exit 1; }
