// Desktops 4 (system) and 5 (daily) fill themselves with the shell's own windows when they are visited empty.
// They are ordinary windows for Hyprland: move, resize, close. bin/hypr.lua puts each one where the mockup has it.
import QtQuick
import Quickshell
import Quickshell.Hyprland
import "../core"

Scope {
    id: s
    readonly property var sets: ({ 4: ["cpu", "processes", "network", "disks", "memory"], 5: ["notes", "weather", "calendar", "music"] })
    readonly property var side: ({ processes: ["cpu", "d"], network: ["processes", "r"], disks: ["network", "d"], memory: ["cpu", "r"], weather: ["notes", "r"], calendar: ["weather", "d"], music: ["calendar", "r"] })
    // on the wrong side of its neighbour: turn the split
    function turn(n) { const g = side[n], w = by(n), a = g && by(g[0]); if (!w || !a) return; if (g[1] === "d" ? Math.abs(w.y - a.y) < 8 : Math.abs(w.x - a.x) < 8) { first(n); Hyprland.dispatch("hl.dsp.layout(\"togglesplit\")"); } }
    property var open: []
    property var todo: []
    readonly property int ws: Wins.ws
    onWsChanged: visit.restart()
    Component.onCompleted: visit.restart()
    Timer { id: visit; interval: 250; onTriggered: if (Conf.desks && s.sets[s.ws] && Wins.empty && !s.todo.length) { const L = s.sets[s.ws]; s.open = s.open.filter(n => !L.includes(n)); s.todo = L.slice(); next.tries = 0; next.restart(); } }
    // one after the other: each one needs the one before it as a neighbour
    Timer {
        id: next; interval: 90; repeat: true; property int tries: 0; property string last: ""; property int step: 0
        onTriggered: {
            if (last && !Wins.all.some(w => w.own && w.name === last) && tries++ < 25) { Wins.look(); return; } tries = 0;
            if (last && step < 2) { if (step++) s.turn(last); else Wins.look(); return; } step = 0;
            if (!s.todo.length) { stop(); last = ""; size.restart(); return; } last = s.todo[0]; s.todo = s.todo.slice(1); s.open = s.open.concat([last]);
        }
    }
    function by(n) { return Wins.all.find(w => w.own && w.name === n); }
    function grow(n, dx, dy) { const w = by(n); if (w && (Math.abs(dx) > 4 || Math.abs(dy) > 4)) Hyprland.dispatch(`hl.dsp.window.resize({ x = ${Math.round(dx)}, y = ${Math.round(dy)}, relative = true, window = "address:${w.id}" })`); }
    // the mockup's proportions
    Timer { id: size; interval: 250; onTriggered: { Wins.look(); again.restart(); } }
    Timer { id: again; interval: 120; onTriggered: {
        if (s.ws === 4) s.first("cpu"); if (s.ws === 5) s.first("notes");
        const c = s.by("cpu"), p = s.by("processes"), d = s.by("disks"), w = s.by("weather"), m = s.by("music"), k = s.by("calendar");
        if (s.ws === 4 && c && p) { const r = s.by("memory"); s.grow("cpu", r ? (c.w + r.w) * .62 - c.w : 0, (c.h + p.h) * .4 - c.h); if (d) later.restart(); } if (s.ws === 5 && w && k) { s.grow("weather", 0, (w.h + k.h) * .55 - w.h); if (m) s.grow("calendar", 320 - k.w, 0); }
    } }
    function first(n) { const w = by(n); if (w) Hyprland.dispatch(`hl.dsp.focus({ window = "address:${w.id}" })`); }
    Timer { id: later; interval: 250; onTriggered: { Wins.look(); disks.restart(); } }
    Timer { id: disks; interval: 120; onTriggered: { const n = s.by("network"), d = s.by("disks"); if (n && d) s.grow("network", 0, d.h - 100); } }
    Variants {
        model: s.open
        DeskWin { required property string modelData; kind: modelData; onGone: s.open = s.open.filter(n => n !== modelData) }
    }
}
