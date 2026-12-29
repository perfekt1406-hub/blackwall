pragma Singleton
// One look at all processes, for whoever asks: top programs while it is open, jobs every half minute.
import QtQuick
import Quickshell
import Quickshell.Io
import "Parse.js" as P

Singleton {
    id: s
    property var before: null
    property real at: 0
    property var names: ({})            // "pid:start" to the script it runs, asked once per process
    property var asking: []
    property var progs: []
    property real uptime: 0
    readonly property bool naming: who.running
    signal looked(bool first)
    // about how many watts a program takes: a share of what the battery gives, by CPU time; -1 on the charger
    function watts(g) { if (Sys.watts < 0.5) return -1; const all = progs.reduce((n, q) => n + q.cpu, 0); return all > 0 ? Sys.watts * g.cpu / Math.max(all, 50) : 0; }
    function look() { if (!cat.running) cat.running = true; }
    function took(t) {
        const i = t.indexOf("\n"), up = parseFloat(t.slice(0, i)) || 0, st = P.stats(t.slice(i + 1)), now = Date.now(), first = !before || now - at > 60000, L = P.programs(st, before, (now - at) / 1000, 100, names), by = {}, start = {};
        for (const p of st) { by[p.pid] = p; start[p.pid + ":" + p.start] = +p.start / 100; }
        for (const g of L) { g.term = g.pids.some(k => P.fromTerminal(by, +k.split(":")[0])); g.secs = Math.max(0, up - Math.min(...g.pids.map(k => start[k]))); }
        before = st; at = now; progs = L; uptime = up; const keep = {}; for (const k in names) if (start[k] !== undefined) keep[k] = names[k];
        const want = st.filter(q => (q.ticks > 20 || q.rss > 3e7) && P.VAGUE.test(q.name) && names[q.pid + ":" + q.start] === undefined); names = keep;
        if (want.length && !who.running) { asking = want; who.command = ["sh", "-c", "for p; do printf '%s\\t' $p; tr '\\0\\n\\t' '\\037  ' < /proc/$p/cmdline 2>/dev/null; echo; done", "sh", ...want.map(q => String(q.pid))]; who.running = true; }
        looked(first);
    }
    Process { id: cat; command: ["sh", "-c", "cat /proc/uptime /proc/[0-9]*/stat 2>/dev/null"]; stdout: StdioCollector { onStreamFinished: s.took(text) } }
    Process { id: who; stdout: StdioCollector { onStreamFinished: { const cmd = {}; for (const l of text.split("\n")) { const i = l.indexOf("\t"); if (i > 0) cmd[l.slice(0, i)] = l.slice(i + 1).split("\x1f"); } const m = Object.assign({}, s.names); for (const q of s.asking) m[q.pid + ":" + q.start] = P.realName(q.name, cmd[q.pid]); s.names = m; } } }
}
