import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Mpris
import "../engine"
import "../engine/Cells.js" as K
import "../core"
import "../core/Edit.js" as E
import "../core/Parse.js" as P
import "../pops"

Frame {
    id: win
    property string kind: ""
    property bool seen: false
    onSeenChanged: { if (!seen) wx.off = 0; if (kind === "notes") { Notes.busy = seen; if (seen) Notes.scan(); else note.store(); } if (seen) { if (kind === "processes") Procs.look(); g.redraw(); } }
    // ---- cpu, network: with every reading; processes: every 3 seconds; only while in view
    Binding { target: Sys; property: "wide"; value: win.seen; when: win.kind === "cpu" }
    Connections { target: Sys; enabled: win.seen && ["cpu", "memory", "network"].includes(win.kind); function onTick() { g.redraw(); } }
    Connections { target: Procs; enabled: win.seen && win.kind === "processes"; function onLooked() { g.redraw(); } }
    Timer { interval: 3000; running: win.seen && win.kind === "processes"; repeat: true; triggeredOnStart: true; onTriggered: Procs.look() }
    // ---- disks
    property var disks: []
    Process { id: df; command: ["sh", "-c", "df -B1 --output=target,size,used -x tmpfs -x devtmpfs -x efivarfs -x overlay -x squashfs | tail -n +2"]; stdout: StdioCollector { onStreamFinished: { const L = [], had = {}; for (const l of text.split("\n")) { const m = /^(.+?)\s+(\d+)\s+(\d+)$/.exec(l.trim()); if (m && +m[2] > 1e9 && !had[m[2] + m[3]]) { had[m[2] + m[3]] = 1; L.push({ n: m[1], size: +m[2], used: +m[3] }); } } win.disks = L; g.redraw(); } } }
    Timer { interval: 60000; running: win.seen && win.kind === "disks"; repeat: true; triggeredOnStart: true; onTriggered: df.running = true }
    // ---- notes, weather, calendar: the pop-ups' own code, drawn into this window
    QtObject { id: host; property var pop: win.kind === "notes" ? note : win.kind === "calendar" ? cal : null; property var at: ({}); function redraw() { g.redraw(); } function close() {} function show(w) {} }
    Note { id: note; host: host }
    Calendar { id: cal; host: host }
    Weather { id: wx; host: host }
    Component.onCompleted: { if (kind === "notes") note.open(); if (kind === "calendar") cal.open(); }
    Component.onDestruction: if (kind === "notes") note.closed()
    // the list of notes comes a moment after the start: then the newest one, not an empty page
    Connections { target: Notes; enabled: win.kind === "notes"; function onChanged() { if (!note.path && !note.dirty && Notes.files.length && note.doc.text().replace(/^#+\s*$/, "") === "") note.load(Notes.files[0].path); g.redraw(); } }
    Connections { target: Wx; enabled: win.kind === "weather"; function onGotChanged() { g.redraw(); } function onFailedChanged() { g.redraw(); } }
    Timer { interval: 20000; running: win.seen && win.kind === "weather"; repeat: true; onTriggered: g.redraw() }
    // ---- music
    readonly property var player: { const L = Mpris.players.values; return L.find(p => p.isPlaying) || L[0] || null; }
    readonly property string song: player ? [player.trackTitle, player.trackArtist, player.isPlaying, player.length].join("|") : ""
    onSongChanged: if (kind === "music") g.redraw()
    Timer { interval: 1000; running: win.seen && win.kind === "music" && !!win.player && win.player.isPlaying; repeat: true; onTriggered: { win.player.positionChanged(); g.redraw(); } }
    readonly property var draws: ({
        cpu: b => {
            const C = K.C, cw = b.w > 66 ? 28 : 0; b.graph(0, 0, b.w - cw - (cw ? 2 : 0), b.h, Sys.hist.cpu); b.put(0, 0, K.padL(Math.round(Sys.cpu), 3) + "%", C.val, "", 1); if (Sys.tmp > 0) b.put(6, 0, Math.round(Sys.tmp) + "°", C.dim);
            if (cw) Sys.cores.slice(0, b.h).forEach((v, i) => { const x = b.w - cw + 1; b.put(x, i, K.padL(i, 2), C.dim); b.meter(x + 3, i, 18, v); b.put(x + 22, i, K.padL(Math.round(v), 3) + "%", C.val); });
        },
        memory: b => {
            const C = K.C, r = Sys.ram, gh = Math.max(1, b.h - 6), g1 = v => v.toFixed(1) + "G"; if (!r.all) return; b.graph(0, 0, b.w, gh, Sys.hist.mem); b.put(0, 0, K.padL(Math.round(Sys.memPct), 3) + "%", C.val, "", 1); b.put(6, 0, `${g1(r.used)} of ${g1(r.all)}`, C.dim);
            const L = [["programs", r.used, r.all], ["cache", r.cache, r.all], ["free", r.free, r.all]]; if (r.swap > 0) L.push(["swap", r.swapped, r.swap]); const mw = Math.max(6, b.w - 23);
            L.forEach(([n, v, all], i) => { const y = b.h - 4 + i; b.put(0, y, n, i ? C.val : C.lab); b.meter(10, y, mw, v / all * 100); b.put(b.w - 5, y, K.padL(g1(v), 5), C.val); b.put(12 + mw, y, K.padL(Math.round(v / all * 100), 3) + "%", C.dim); });
        },
        processes: b => {
            const C = K.C, w = b.w, bat = Sys.watts >= 0.5, nw = w - (bat ? 25 : 16); b.fill(0, 0, w, 1, C.slab); b.put(1, 0, "name", C.lab, C.slab, 1); b.put(w - 15, 0, "cpu%", C.lab, C.slab, 1); b.put(w - 4, 0, "mem", C.lab, C.slab, 1); if (bat) b.put(w - 25, 0, "about W", C.lab, C.slab, 1);
            Procs.progs.slice().sort((p, q) => q.cpu - p.cpu || q.mem - p.mem).slice(0, b.h - 1).forEach((p, i) => { b.put(1, i + 1, K.fit(p.name, nw - 2), p.off ? C.dim : C.val); b.put(w - 17, i + 1, K.padL(p.cpu.toFixed(1), 6), p.cpu > 50 ? C.lab : C.val); b.put(w - 8, i + 1, K.padL(P.size(p.mem), 7), C.dim); if (bat) b.put(w - 25, i + 1, K.padL(Procs.watts(p).toFixed(1), 7), C.dim); });
        },
        network: b => {
            const C = K.C, a = Math.ceil(b.h / 2), top = k => Math.max(1e5, ...Sys.hist[k].slice(-b.w * 2)); b.graph(0, 0, b.w, a, Sys.hist.down, top("down")); b.graph(0, a, b.w, b.h - a, Sys.hist.up, top("up"), "#6e6e6e");
            b.put(0, 0, `down ${P.rate(Sys.down)}/s `, C.val, "#010101"); b.put(0, a, `up ${P.rate(Sys.up)}/s `, C.val, "#010101");
        },
        disks: b => { const C = K.C, mw = Math.max(6, b.w - 32); if (!win.disks.length) b.put(0, 0, "Looking", C.dim); win.disks.slice(0, b.h).forEach((d, i) => { b.put(0, i, K.fit(d.n, 9), C.lab); b.meter(10, i, mw, d.used / d.size * 100); b.put(12 + mw, i, `${P.size(d.used)} of ${P.size(d.size)}`, C.dim); }); },
        weather: b => wx.panel(b, -2, -1, b.w + 4, b.h + 2),
        notes: b => {
            const C = K.C, on = win.on, lw = b.w > 70 ? 26 : 0, L = note.seen(), room = Math.max(1, Math.floor((b.h - 3) / 2)), at = Math.max(0, L.findIndex(f => f.path === note.path)), top = Math.max(0, at - room + 1);
            if (lw) { L.slice(top, top + room).forEach((f, k) => { const me = f.path === note.path, y = 1 + k * 2; if (me) b.fill(0, y, lw - 2, 1, C.slab); b.put(1, y, K.fit(E.name(Notes.text(f.path)), lw - 4), me ? C.lab : C.val, me ? C.slab : "", me); b.put(1, y + 1, Qt.formatDate(new Date(f.at), "d MMM"), C.dim); b.click(0, y, lw, 2, () => note.load(f.path)); }); if (!L.length) b.put(1, 1, "No notes yet", C.dim); b.put(1, b.h - 1, "+", C.lab); b.put(3, b.h - 1, "new note", C.val); b.click(0, b.h - 1, lw, 1, () => note.fresh()); for (let j = 1; j < b.h - 1; j++) b.put(lw, j, "│", "w.14"); }
            const X = lw ? lw + 3 : 1; note.body(b, X, 1, b.w - X - 2, b.h - 3, on); b.hints(X, b.h - 1, [["^n", "new"], ["^d", "delete"], ["^z", "undelete"]]);
        },
        calendar: b => {
            const C = K.C, d = cal.day, Y = d.getFullYear(), M = d.getMonth(), first = (new Date(Y, M, 1).getDay() + 6) % 7, n = new Date(Y, M + 1, 0).getDate(), now = Plans.key(new Date()), x = Math.max(0, Math.floor((b.w - 34) / 2)); b.put(x, 0, Qt.formatDate(d, "MMMM yyyy").toLowerCase(), C.lab, "", 1);
            "mo tu we th fr sa su".split(" ").forEach((s, i) => b.put(x + i * 5, 1, K.padL(s, 3), C.dim)); for (let i = 1; i <= n; i++) { const q = first + i - 1, D = new Date(Y, M, i, 12), t = Plans.key(D) === now, me = i === d.getDate(), cx = x + (q % 7) * 5, y = 2 + Math.floor(q / 7), bg = t ? C.lab : me && win.on ? C.slab : ""; b.put(cx, y, K.padL(i, 3) + (Plans.of(D).some(p => !p.done) ? "•" : " "), t ? C.ink : q % 7 > 4 ? C.dim : C.val, bg, t); b.click(cx, y, 5, 1, () => { cal.day = D; cal.row = -1; }); } b.click(0, 0, b.w, 8, () => {}, k => cal.month(k > 0 ? -1 : 1));
            const L = Plans.of(d); L.slice(0, b.h - 10).forEach((t, i) => { const y = 9 + i, me = i === cal.row, bg = me ? C.hover : ""; if (me) b.fill(0, y, b.w, 1, bg); b.put(x, y, t.done ? "[x]" : "[ ]", t.done ? C.dim : C.lab, bg); b.put(x + 4, y, K.h12(t.t), C.dim, bg); b.put(x + 13, y, K.fit(t.s, b.w - x - 14), t.done ? C.dim : C.val, bg); b.click(0, y, b.w, 1, () => Plans.tick(d, i)); });
            const y = 9 + Math.min(L.length, b.h - 10); if (cal.typing) { const e = b.put(x, y, K.clean(cal.typed).slice(-(b.w - x - 2)), C.val); b.put(e, y, " ", C.ink, C.lab); if (!cal.typed) b.put(x + 2, y, "2pm what to do", C.dim); } else if (!L.length) b.put(x, y, "Nothing planned", C.dim); b.put(x, b.h - 1, "a", C.lab); b.put(x + 2, b.h - 1, "add", C.dim); b.click(x, b.h - 1, 5, 1, () => cal.key("a"));
        },
        music: b => {
            const C = K.C, p = win.player; if (!p) { b.put(1, 1, "Nothing is playing", C.dim); return; } const len = p.length > 0 ? p.length : 0, pos = Math.max(0, p.position || 0), gw = b.w - 2, gh = Math.max(1, Math.min(6, b.h - 8));
            b.put(1, 1, K.fit(p.trackTitle || "Unknown", gw), C.lab, "", 1); b.put(1, 2, K.fit(p.trackArtist || "", gw), C.val); b.put(1, 3, K.fit(p.identity || "", gw), C.dim); if (len && len < 1e6) { for (let j = 0; j < gh; j++) b.bars(1, 5 + j, gw, pos / len * 100); b.click(1, 5, gw, gh, (btn, x) => { if (p.canSeek) p.position = len * (x + .5) / gw; }); b.put(1, b.h - 2, P.clock(pos), C.val); const e = P.clock(len); b.put(b.w - 1 - e.length, b.h - 2, e, C.dim); }
            const parts = [["prev", () => p.previous()], [p.isPlaying ? "pause" : "play ", () => p.togglePlaying()], ["next", () => p.next()]]; let x = Math.floor((b.w - 19) / 2); for (const [t, fn] of parts) { b.put(x, b.h - 2, t, C.val); b.click(x, b.h - 2, t.length, 1, fn); x += t.length + 3; }
        }
    })
    name: K.title(kind); on: g.activeFocus && g.Window.active
    onOnChanged: g.redraw()
    Grid {
        id: g; x: 16; y: 20; width: win.width - 32; height: win.height - 40; theme: Conf.theme; glow: Conf.fx; paint: b => { const f = win.draws[win.kind]; if (f) f(b); }
        Keys.onPressed: e => {
            const p = host.pop || (win.kind === "weather" ? wx : null), N = { [Qt.Key_Escape]: "Escape", [Qt.Key_Return]: "Enter", [Qt.Key_Enter]: "Enter", [Qt.Key_Tab]: "Tab", [Qt.Key_Backspace]: "Backspace", [Qt.Key_Delete]: "Delete", [Qt.Key_Up]: "Up", [Qt.Key_Down]: "Down", [Qt.Key_Left]: "Left", [Qt.Key_Right]: "Right", [Qt.Key_Home]: "Home", [Qt.Key_End]: "End" }; if (win.kind === "music" && win.player && e.text === " ") { win.player.togglePlaying(); return; } if (!p || (e.modifiers & Qt.MetaModifier)) return;
            if ((e.modifiers & Qt.ControlModifier) && e.key >= Qt.Key_A && e.key <= Qt.Key_Z) { if (p.ctrl && e.key !== Qt.Key_F) p.ctrl(String.fromCharCode(e.key).toLowerCase()); } else { const k = N[e.key] || e.text; if (k) p.key(k); } g.redraw(); e.accepted = true;
        }
    }
    MouseArea { anchors.fill: parent; z: 1; acceptedButtons: Qt.AllButtons; onPressed: m => { g.forceActiveFocus(); m.accepted = false; } }
}
