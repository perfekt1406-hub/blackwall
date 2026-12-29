#!/bin/bash
# As root in the VM: unit tests, then a script on the hidden screen. One core, lowest priority, capped memory.
# run.sh SRCDIR SCRIPT; MEM=450 for a smaller limit when memory is short (it wants 600 MB more than the limit free)
M=${MEM:-1200}; A=$(awk '/MemAvailable/{print int($2/1024)}' /proc/meminfo); [ $A -lt $((M + 600)) ] && { echo "too little memory free: $A MB, not testing"; exit 3; }
[ -x /tmp/swayroot/usr/bin/sway ] || bash "$1/test/get-display.sh" | tail -2
rm -rf /tmp/tuistage; mkdir -p /tmp/tuistage; chown -R user:user /tmp/tuistage "$1"
systemd-run --quiet --wait --pipe --collect --uid=user --gid=user -p CPUQuota=100% -p MemoryMax=${M}M -p MemorySwapMax=0 -p Nice=19 -p CPUWeight=1 -p RuntimeMaxSec=${MAX:-55} -E TUI_TEST=1 -E SIZE="$SIZE" -E BG="$BG" bash -c "
cd '$1'; QT_FORCE_STDERR_LOGGING=1 QT_QPA_PLATFORM=offscreen timeout 15 /usr/lib/qt6/bin/qml test/unit.qml 2>&1 | sed 's/^qml: //' | tail -20
dbus-run-session -- bash test/stage.sh '$1' '$2' 2>/tmp/tuistage/err"
