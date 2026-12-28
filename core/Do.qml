pragma Singleton
// Everything that changes something outside the shell goes through here. With TUI_TEST set it is only written down,
// so tests can press every button without touching the real Wi-Fi, power or programs.
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: d
    readonly property bool test: !!Quickshell.env("TUI_TEST")
    property var log: []
    signal said(string text, bool bad)
    function say(text, bad) { said(text, !!bad); }
    function note(what) { log.push(what); }
    function run(cmd) { note("run " + cmd.join(" ")); if (!test) Quickshell.execDetached(cmd); }
    // the shell runs as a service and lacks what a session tells its programs: without XDG_SESSION_TYPE Spotify looks for X11 and quits
    // each program in a scope of its own: in the shell's unit it would be killed when the shell is stopped
    readonly property string own: 'systemd-run --user --scope --quiet --collect true 2>/dev/null && exec systemd-run --user --scope --quiet --collect -- "$@"; exec "$@"'
    function launch(a) { act("launch " + a.id, () => Quickshell.execDetached({ command: ["sh", "-c", own, "sh"].concat(a.runInTerminal ? ["kitty"] : [], a.command), workingDirectory: a.workingDirectory || Quickshell.env("HOME"), environment: { XDG_SESSION_TYPE: "wayland" } })); }
    function act(what, fn) { note(what); if (!test) fn(); }
    // stop, pause or go on: only processes that are still the same ones (number and start time)
    function signalAll(sig, name, pids) {
        note(`signal ${sig} ${name} ${pids.length}`); if (test) return;
        killer.createObject(d, { command: ["sh", "-c", "sig=$1; shift; bad=0; for p; do s=$(sed 's/.*) //' /proc/${p%%:*}/stat 2>/dev/null | cut -d' ' -f20); [ \"$s\" = \"${p#*:}\" ] || continue; kill -$sig ${p%%:*} 2>/dev/null || bad=1; done; exit $bad", "sh", sig, ...pids], who: name }).running = true;
    }
    Component { id: killer; Process { id: k; property string who; onExited: code => { if (code) d.say(`Not allowed to do that to ${who}`, true); k.destroy(); } } }
}
