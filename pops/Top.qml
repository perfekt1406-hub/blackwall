import QtQuick
import "../core"
import "../core/Parse.js" as P
import "../engine/Cells.js" as K
Pop {
    id: p
    property string by: "cpu"
    property var order: []              // names; stays put while it is open, so the chosen row never becomes another program
    property var now: ({})
    property int looks: 0
    // stopping one of these takes the desktop down with it
    readonly property var never: ["Hyprland", "qs", "quickshell", "systemd", "dbus-broker", "dbus-broker-lau", "dbus-daemon", "(sd-pam)", "pipewire", "wireplumber", "pipewire-pulse", "start-hyprland", "greetd", "login", "sway"]
    function open() { order = []; now = ({}); looks = 0; Procs.look(); }
    function sorted() { return Object.values(now).sort((a, b) => b[by] - a[by]).slice(0, 8).map(g => g.name); }
    Connections { target: Procs; enabled: p.active; function onLooked(first) { const o = {}; for (const g of Procs.progs) o[g.name] = g; p.now = o; p.looks++; if (!first && !p.order.length && p.looks > 1 && (!Procs.naming || p.looks > 4)) p.order = p.sorted(); p.host.redraw(); } }
    Timer { interval: p.order.length ? 2000 : 600; running: p.active; repeat: true; onTriggered: Procs.look() }
    function draw(b) {
        const L = order.filter(n => now[n]), w = 60, h = Math.max(1, L.length) + 5; sel = Math.max(0, Math.min(sel, L.length - 1)); b.pop(1, 2, w, h, "top programs", (by === "cpu" ? "by cpu" : "by memory") + (now[L[sel]] && Procs.watts(now[L[sel]]) >= 0 ? `, about ${Procs.watts(now[L[sel]]).toFixed(1)} W` : ""));
        if (!L.length) b.put(4, 4, "Measuring", c.dim);
        L.forEach((n, i) => { const g = now[n], yy = 4 + i, on = i === sel, bg = on ? c.hover : ""; if (on) b.fill(2, yy, w - 2, 1, bg); b.put(4, yy, K.fit(n, 20), g.off ? c.dim : on ? c.lab : c.val, bg, on); b.bars(26, yy, 14, by === "cpu" ? Math.min(100, g.cpu / 4) : Math.min(100, g.mem / 1e9 / Math.max(1, Sys.memUsed) * 100)); b.put(42, yy, g.off ? " paused" : K.padL(g.cpu < 99.95 ? g.cpu.toFixed(1) : Math.round(g.cpu), 6) + "%", g.off ? c.lab : c.val, bg); b.put(50, yy, K.padL(P.size(g.mem), 8), c.dim, bg); b.click(2, yy, w - 2, 1, () => { sel = i; asked = ""; }); });
        const g = now[L[sel]]; b.hints(4, 2 + h - 2, !g ? [["esc", "close"]] : never.includes(g.name) ? [["tab", by === "cpu" ? "by memory" : "by cpu"], ["", "part of the desktop, cannot be stopped"]] : [["p", g.off ? "go on" : "pause"], ["x", asked === g.name ? "again to stop it" : "stop"], ["tab", by === "cpu" ? "by memory" : "by cpu"]]);
    }
    function key(k) {
        const L = order.filter(n => now[n]), g = now[L[sel]]; if (k !== "x") asked = ""; if (move(k, L.length)) return true;
        if (k === "Tab") { by = by === "cpu" ? "mem" : "cpu"; order = sorted(); sel = 0; return true; } if (!g || never.includes(g.name)) return k === "p" || k === "x";
        if (k === "p") { Do.signalAll(g.off ? "CONT" : "STOP", g.name, g.pids); Procs.look(); } else if (k === "x") twice(g.name, () => { Do.signalAll("TERM", g.name, g.pids); if (g.off) Do.signalAll("CONT", g.name, g.pids); Do.say(`Stopping ${g.name}`); Procs.look(); }); else return false; return true;
    }
}
