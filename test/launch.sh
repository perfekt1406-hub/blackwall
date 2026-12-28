# starting programs for real: made-up entries that only write down what they got
A=$HOME/.local/share/applications; mkdir -p $A; printf '#!/bin/sh\necho "$XDG_SESSION_TYPE|$PWD|$1" > %s/$1.got\n' $T > $T/prog; chmod 755 $T/prog
printf "[Desktop Entry]\nType=Application\nName=Zzprobe\nExec=$T/prog plain %%U\n" > $A/zzprobe.desktop; printf "[Desktop Entry]\nType=Application\nName=Zzterm\nTerminal=true\nExec=$T/prog term\n" > $A/zzterm.desktop
mkdir -p $T/bin; printf '#!/bin/sh\necho "$@" > %s/kitty.got; exec "$@"\n' $T > $T/bin/kitty; chmod 755 $T/bin/kitty
mkdir -p launch/core; cp $SRC/core/Do.qml launch/core/; echo 'singleton Do Do.qml' > launch/core/qmldir
cat > launch/shell.qml <<'Q'
import Quickshell
import QtQuick
import "core"
ShellRoot { property int n: DesktopEntries.applications.values.length; Timer { interval: 2500; running: true; onTriggered: { console.log("entries", DesktopEntries.applications.values.length, "test", Do.test, DesktopEntries.applications.values.filter(a => /^Zz/.test(a.name)).map(a => JSON.stringify([a.name, a.command, a.runInTerminal, a.workingDirectory]))); for (const a of DesktopEntries.applications.values) if (/^Zz/.test(a.name)) Do.launch(a); } } }
Q
env -u TUI_TEST PATH=$T/bin:$PATH qs -p launch > launch.log 2>&1 & L=$!; sleep 7; kill $L
ok "program gets the session type and a folder" '[ "$(cat plain.got)" = "wayland|$HOME|plain" ]' 'cat plain.got; grep -a "entries\|rror" launch.log'; ok "terminal program in kitty" 'grep -q "prog term" kitty.got && grep -q "^wayland" term.got' 'cat kitty.got term.got launch.log'
