pragma Singleton
// Long jobs. Started ones ("job make" in the launcher) run as their own systemd units and leave a small folder with
// their output and exit code, so they go on, and are still known, when the shell restarts. Busy programs from a
// terminal are found by looking.
import QtQuick
import Quickshell
import Quickshell.Io
import "Parse.js" as P

Singleton {
    id: s
    readonly property string dir: Quickshell.stateDir + "/jobs"
    property var started: []            // { id, cmd, at, line, off }
    property var found: ({})
    property int waitMs: Number(Quickshell.env("TUI_BUSY_MS")) || 300000
    readonly property var list: started.map(j => ({ id: j.id, name: j.cmd, secs: Math.max(0, (tickAt - j.at) / 1000), line: j.line, off: j.off, mine: true })).concat(Object.keys(found).filter(n => found[n].job).map(n => ({ id: "busy:" + n, name: n, secs: found[n].secs, line: "", off: found[n].off, mine: false }))).sort((a, b) => b.secs - a.secs)
    property real tickAt: Date.now()
    signal changed()
    onListChanged: changed()
    function run(cmd) {
        cmd = cmd.trim(); if (!cmd) return; const id = "tui-job-" + Date.now().toString(36);
        go.queue = go.queue.concat([["sh", "-c", "mkdir -p \"$1/$2\" && printf '%s' \"$3\" > \"$1/$2/cmd\" && systemd-run --user --quiet --collect --unit=\"$2\" --working-directory=\"$HOME\" -p StandardOutput=append:\"$1/$2/log\" -p StandardError=append:\"$1/$2/log\" sh -c '\"${SHELL:-/bin/sh}\" -lc \"$2\"; echo $? > \"$1/exit\"' sh \"$1/$2\" \"$3\"", "sh", dir, id, cmd]]); go.next(); Do.note("job " + cmd);
    }
    function pids(j) { const g = Procs.progs.find(q => q.name === j.name); return g ? g.pids : []; }
    function pause(j) { if (j.mine) { Do.note("job pause " + j.name); unit(["kill", "-s", j.off ? "SIGCONT" : "SIGSTOP", j.id + ".service"]); started = started.map(x => x.id === j.id ? Object.assign({}, x, { off: !x.off }) : x); } else { Do.signalAll(j.off ? "CONT" : "STOP", j.name, pids(j)); Procs.look(); } }
    function stop(j) { if (j.mine) { Do.note("job stop " + j.name); stopped[j.id] = true; if (j.off) unit(["kill", "-s", "SIGCONT", j.id + ".service"]); unit(["stop", "--no-block", j.id + ".service"]); } else { stopped[j.id] = true; Do.signalAll("TERM", j.name, pids(j)); if (j.off) Do.signalAll("CONT", j.name, pids(j)); Procs.look(); } }
    function output(j) { if (j.mine) Do.run(["kitty", "--title", "output", "sh", "-c", "exec less -R +F \"$1\"", "sh", `${dir}/${j.id}/log`]); }
    property var stopped: ({})
    function unit(a) { Quickshell.execDetached(["systemctl", "--user", "--quiet", ...a]); }
    Process { id: go; property var queue: []; function next() { if (running || !queue.length) return; command = queue[0]; queue = queue.slice(1); running = true; } onExited: code => { if (code) Do.say("Could not start that job", true); s.look(); next(); } }
    // one line per job: id, start, exit code or "-", is its unit there, command (first line), last line of output
    function look() { if (!ls.running) ls.running = true; }
    Process {
        id: ls; running: true; command: ["sh", "-c", "cd \"$1\" 2>/dev/null || exit 0; for d in tui-job-*; do [ -f \"$d/cmd\" ] || continue; e=-; [ -s \"$d/exit\" ] && e=$(cat \"$d/exit\"); a=n; systemctl --user -q is-active \"$d.service\" && a=y; printf '%s\\t%s\\t%s\\t%s\\t%s\\t%s\\n' \"$d\" \"$(stat -c %.3Y \"$d/cmd\")\" \"$e\" $a \"$(head -1 \"$d/cmd\" | tr '\\t' ' ')\" \"$(tail -c 2000 \"$d/log\" 2>/dev/null | tr '\\r' '\\n' | grep -v '^[[:space:]]*$' | tail -1 | tr '\\t' ' ' | cut -c1-300)\"; done", "sh", s.dir]
        stdout: StdioCollector { onStreamFinished: s.took(text) }
    }
    function took(t) {
        const now = Date.now(), L = [], done = []; for (const l of t.split("\n")) { const [id, at, code, alive, cmd, line] = l.split("\t"); if (!id || cmd === undefined) continue; if (code === "-" && (alive === "y" || now - at * 1000 < 4000)) { const o = started.find(x => x.id === id); L.push({ id: id, cmd: cmd, at: at * 1000, line: line || "", off: !!o && o.off }); } else done.push({ id: id, cmd: cmd, at: at * 1000, code: code, line: line || "" }); }
        tickAt = now; started = L;
        for (const j of done) { const w = stopped[j.id], ok = j.code === "0"; if (!w) Noti.tell("jobs", ok ? `${j.cmd} finished` : `${j.cmd} failed`, `ran for ${P.span((now - j.at) / 1000)}` + (ok ? "" : j.code === "-" ? ", ended without an exit code" : `, exit code ${j.code}`) + (j.line ? ": " + j.line : ""), !ok); Quickshell.execDetached(["sh", "-c", "mkdir -p \"$1/old\" && mv -- \"$1/$2\" \"$1/old/\" && cd \"$1/old\" && ls -1t | tail -n +21 | while read -r f; do case $f in tui-job-*) rm -r -- \"$f\";; esac; done", "sh", dir, j.id]); }
    }
    Timer { interval: 2000; repeat: true; running: s.started.length > 0; onTriggered: s.look() }
    // busy programs
    Timer { interval: Math.min(30000, Math.max(1000, s.waitMs / 4)); repeat: true; running: true; triggeredOnStart: true; onTriggered: Procs.look() }
    Connections { target: Procs; function onLooked(first) { if (first) return; const own = ["Hyprland", "qs", "quickshell", "kitty", "sway"], r = P.watchBusy(s.found, Procs.progs.filter(g => !own.includes(g.name) && (!Do.test || /^busytest/.test(g.name))), Date.now(), s.waitMs); s.found = r.found; for (const e of r.ended) { if (s.stopped["busy:" + e.name]) delete s.stopped["busy:" + e.name]; else Noti.tell("jobs", `${e.name} ended`, `ran for ${P.span(e.secs)}`); } } }
    // the charger went away while something is running
    Connections { target: Sys; function onPluggedChanged() { if (!Sys.plugged && s.list.length) Noti.tell("battery", `Unplugged while ${s.list[0].name} is running`, `${Sys.batPct}% left, everything shuts down at ${Conf.stopAt}%`); } }
}
