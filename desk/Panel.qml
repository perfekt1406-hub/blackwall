import QtQuick
import QtQuick.Effects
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
    Connections { target: Sys; enabled: win.seen && ["cpu", "gpu", "memory", "network"].includes(win.kind); function onTick() { g.redraw(); } }
    Connections { target: Procs; enabled: win.seen && win.table2; function onLooked() { g.redraw(); } }
    Timer { interval: 3000; running: win.seen && win.kind === "processes"; repeat: true; triggeredOnStart: true; onTriggered: Procs.look() }
    readonly property bool table2: kind === "processes" || kind === "largest"
    // ---- today, this week
    SystemClock { id: clk; precision: SystemClock.Minutes; onDateChanged: if (["clock", "week", "calendar"].includes(win.kind)) g.redraw() }
    Connections { target: Plans; enabled: ["clock", "week", "calendar"].includes(win.kind); function onDaysChanged() { g.redraw(); } }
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
    Connections { target: Wx; enabled: win.kind === "weather" || win.kind === "week"; function onGotChanged() { g.redraw(); } function onFailedChanged() { g.redraw(); } }
    Timer { interval: 20000; running: win.seen && win.kind === "weather"; repeat: true; onTriggered: g.redraw() }
    // ---- music
    readonly property var player: { const L = Mpris.players.values; return L.find(p => p.isPlaying) || L[0] || null; }
    readonly property string song: player ? [player.trackTitle, player.trackArtist, player.trackAlbum, player.isPlaying, player.length].join("|") : ""
    onSongChanged: if (kind === "music") g.redraw()
    Timer { interval: 1000; running: win.seen && win.kind === "music" && !!win.player && win.player.isPlaying; repeat: true; onTriggered: { win.player.positionChanged(); g.redraw(); } }
    readonly property var draws: ({
        // a big number, the last minutes, and every core as a column
        cpu: b => {
            const C = K.C, n = Math.max(1, Sys.cores.length), cw = Math.max(1, Math.min(3, Math.floor(48 / n) - 1)), ew = b.w > 100 ? n * (cw + 1) : 0, lw = b.w > 100 ? 20 : 0, gw = b.w - lw - ew - (ew ? 3 : 0), h = b.h - 1;
            if (lw) win.number(b, Sys.cpu, [["temp", Sys.tmp > 0 ? Math.round(Sys.tmp) + "°" : ""], ["cores", String(n)], ["up", Procs.uptime > 0 ? P.span(Procs.uptime) : ""]]);
            b.graph(lw, 1, gw, h - 2, Sys.hist.cpu); win.past(b, lw, h, gw);
            if (ew) Sys.cores.forEach((v, i) => { const x = b.w - ew + 1 + i * (cw + 1); for (let j = 1; j < h - 1; j++) b.put(x, j, "⣿".repeat(cw), "w.08"); b.graph(x, 1, cw, h - 2, Array(cw * 2).fill(Math.max(v, 3)), 100); b.put(x, h, K.padL(i, Math.min(2, cw)), v > 50 ? C.lab : C.dim); });
        },
        gpu: b => {
            const C = K.C, lw = b.w > 60 ? 20 : 0, vram = Sys.nvAll > 0, h = b.h - (vram ? 3 : 1), gw = b.w - lw;
            if (lw) win.number(b, Sys.gpu, [["temp", Sys.nvTmp > 0 ? Math.round(Sys.nvTmp) + "°" : ""], ["power", Sys.nvW > 0 ? Math.round(Sys.nvW) + " W" : ""]]);
            b.graph(lw, 1, gw, h - 2, Sys.hist.gpu); win.past(b, lw, h, gw);
            if (vram) { const t = `${Sys.nvUsed.toFixed(1)} of ${Sys.nvAll.toFixed(1)}G`; b.put(1, b.h - 1, "memory", C.dim); b.meter(lw || 9, b.h - 1, gw - t.length - 2 - (lw ? 0 : 9), Sys.nvUsed / Sys.nvAll * 100); b.put(b.w - t.length, b.h - 1, t, C.val); }
        },
        // what the memory is made of, as one thick bar
        memory: b => {
            const C = K.C, r = Sys.ram, g1 = v => v.toFixed(1) + "G", w = b.w - 2, th = Math.max(1, Math.min(3, b.h - 8)); if (!r.all) return;
            b.put(1, 1, Math.round(Sys.memPct) + "%", C.lab, "", 1); b.put(6, 1, "in use", C.dim); const t = g1(r.all) + " in all"; b.put(b.w - 1 - t.length, 1, t, C.dim);
            const a = Math.round(r.used / r.all * w), c = Math.min(w, a + Math.round(r.cache / r.all * w)); for (let j = 0; j < th; j++) for (let i = 0; i < w; i++) b.put(1 + i, 3 + j, "▌", i < a ? C.lab : i < c ? "#7c7c7c" : "w.13");
            let x = 1; for (const [n, v, k] of [["programs", r.used, C.lab], ["cache", r.cache, "#7c7c7c"], ["free", r.free, "w.22"]]) { b.put(x, 4 + th, "▌", k); b.put(x + 2, 4 + th, n, C.dim); b.put(x + 3 + n.length, 4 + th, g1(v), C.val); x += Math.floor(w / 3); }
            if (r.swap > 0 && b.h > 7 + th) { const s = `${g1(r.swapped)} of ${g1(r.swap)}`; b.put(1, b.h - 2, "swap", C.dim); b.meter(10, b.h - 2, w - 12 - s.length, r.swapped / r.swap * 100); b.put(b.w - 1 - s.length, b.h - 2, s, C.val); }
        },
        // down stands on the line, up hangs from it
        network: b => {
            const C = K.C, a = Math.ceil((b.h - 3) * .6), z = b.h - 3 - a, top = k => Math.max(1e5, ...Sys.hist[k].slice(-b.w * 2)), pair = (y, n, v, m, mv) => { const e = b.put(1, y, n, C.dim) + 1; b.put(e, y, v, C.lab, "", 1); if (mv) { b.put(b.w - 1 - mv.length, y, mv, C.val); b.put(b.w - 2 - mv.length - m.length, y, m, C.dim); } };
            b.graph(0, 2, b.w, a, Sys.hist.down, top("down")); b.graph(0, 2 + a, b.w, z, Sys.hist.up, top("up"), "#6e6e6e", true);
            pair(1, "down", P.rate(Sys.down) + "/s", "highest", P.rate(top("down")) + "/s"); pair(b.h - 1, "up", P.rate(Sys.up) + "/s", "today", Web.usedToday > 0 ? P.size(Web.usedToday) : "");
        },
        disks: b => {
            const C = K.C, L = win.disks, st = L.length * 3 <= b.h ? 3 : 2; if (!L.length) b.put(1, 1, "Looking", C.dim);
            L.slice(0, Math.floor((b.h + st - 2) / st)).forEach((d, i) => { const y = (st === 3 ? 1 : 0) + i * st, v = d.used / d.size * 100, t = `${P.size(d.size - d.used)} free`, q = Math.round(v) + "%"; b.put(1, y, K.fit(d.n, b.w - 24), C.lab, "", 1); b.put(b.w - 1 - q.length, y, q, v > 90 ? C.lab : C.val, "", v > 90); b.put(b.w - 7 - t.length, y, t, C.dim); b.meter(1, y + 1, b.w - 2, v); });
        },
        processes: b => win.table(b, (p, q) => q.cpu - p.cpu || q.mem - p.mem, p => p.cpu, 25),
        largest: b => win.table(b, (p, q) => q.mem - p.mem, p => p.mem, 5e8),
        weather: b => wx.panel(b, -2, -1, b.w + 4, b.h + 2),
        clock: b => {
            const C = K.C, d = clk.date, [t, ap] = K.h12(Qt.formatTime(d, "HH:mm")).split(" "), big = b.w >= 62 && b.h >= 12, e = big ? b.big(1, 1, t, C.lab, 4, 2) : b.big(1, 1, t); b.put(Math.min(b.w - 2, e + 1), big ? 10 : 5, ap, C.val);
            b.put(1, b.h - 1, Qt.formatDate(d, "dddd d MMMM").toLowerCase(), C.val, "", 1);
            const hm = Qt.formatTime(d, "HH:mm"), n = Plans.of(d).find(p => !p.done && p.t > hm); if (n) { const s = K.fit(`${K.h12(n.t)} ${n.s}`, b.w - 28); b.put(b.w - 1 - s.length, b.h - 1, s, C.dim); }
        },
        // the seven days after today (today is in the calendar): the weather over what is planned
        week: b => {
            const C = K.C, cw = Math.floor((b.w + 3) / 7), w = cw - 5, now = new Date(), L = [1, 2, 3, 4, 5, 6, 7].map(i => { const D = new Date(now.getFullYear(), now.getMonth(), now.getDate() + i, 12), k = Plans.key(D); return { D: D, w: Wx.w ? Wx.w.all.find(x => x.day === k) : null, p: Plans.of(D) }; });
            const K7 = L.filter(q => q.w), lo = Math.min(...K7.map(q => q.w.lo)), sc = w / Math.max(1, Math.max(...K7.map(q => q.w.hi)) - lo);
            L.forEach((q, i) => {
                const x = 1 + i * cw, day = i ? Qt.formatDate(q.D, "dddd").toLowerCase() : "tomorrow"; if (i) for (let j = 1; j < b.h; j++) b.put(x - 3, j, "│", "w.14");
                b.put(x, 1, day, C.lab, "", 1); const num = Qt.formatDate(q.D, "d MMM").toLowerCase(); b.put(x + w - num.length, 1, num, C.dim);
                if (q.w) { const from = Math.floor((q.w.lo - lo) * sc), to = Math.max(from + 1, Math.round((q.w.hi - lo) * sc)), hi = q.w.hi + "°", l = q.w.lo + "°", rain = q.w.rain.length ? Math.max(...q.w.rain) : 0;
                    b.put(x, 2, K.fit(q.w.sky + (rain >= 10 && w > 24 ? `, ${Math.round(rain)}%` : ""), w - 9), C.val); b.put(x + w - hi.length - l.length - 1, 2, l, C.dim); b.put(x + w - hi.length, 2, hi, C.lab); for (let k = 0; k < w; k++) b.put(x + k, 3, "▌", k >= from && k < to ? K.level(((k + 1) / w) * 110) : "w.10"); }
                let y = 5; const last = b.h - 1; q.p.some((t, k) => {
                    const at = K.h12(t.t), in_ = 4 + (at ? at.length + 1 : 0), more = q.p.length - k, L2 = K.wrap(t.s, w - in_, 2), n = y + L2.length - 1 > last - (more > 1 ? 1 : 0) ? 1 : L2.length; if (y > last || y === last && more > 1) { b.put(x, last, `${more} more`, C.dim); return true; }
                    b.put(x, y, t.done ? "[x]" : "[ ]", t.done ? C.low : C.lab); if (at) b.put(x + 4, y, at, C.dim); (n === 1 ? K.wrap(t.s, w - in_, 1) : L2).forEach((s, j) => b.put(x + in_, y + j, s, t.done ? C.low : C.val)); b.click(x, y, w, n, () => Plans.tick(q.D, k)); y += n; return false;
                });
            });
        },
        notes: b => {
            const C = K.C, on = win.on, lw = b.w > 70 ? 26 : 0, L = note.seen(), room = Math.max(1, Math.floor((b.h - 3) / 2)), at = Math.max(0, L.findIndex(f => f.path === note.path)), top = Math.max(0, at - room + 1);
            if (lw) { L.slice(top, top + room).forEach((f, k) => { const me = f.path === note.path, y = 1 + k * 2; if (me) b.fill(0, y, lw - 2, 1, C.slab); b.put(1, y, K.fit(E.name(Notes.text(f.path)), lw - 4), me ? C.lab : C.val, me ? C.slab : "", me); b.put(1, y + 1, Qt.formatDate(new Date(f.at), "d MMM"), C.low); b.click(0, y, lw, 2, () => note.load(f.path)); }); if (!L.length) b.put(1, 1, "No notes yet", C.dim); b.put(1, b.h - 1, "+", C.lab); b.put(3, b.h - 1, "new note", C.val); b.click(0, b.h - 1, lw, 1, () => note.fresh()); for (let j = 1; j < b.h; j++) b.put(lw, j, "│", "w.14"); }
            const X = lw ? lw + 3 : 1; note.body(b, X, 1, b.w - X - 2, b.h - 3, on, true); b.hints(X, b.h - 1, [["^n", "new"], ["^d", "delete"], ["^z", "undelete"]]);
        },
        calendar: b => {
            const C = K.C, d = cal.day, Y = d.getFullYear(), M = d.getMonth(), first = (new Date(Y, M, 1).getDay() + 6) % 7, n = new Date(Y, M + 1, 0).getDate(), now = Plans.key(new Date()), st = Math.max(4, Math.min(9, Math.floor((b.w - 1) / 7))), x = 1; b.put(x, 1, Qt.formatDate(d, "MMMM yyyy").toLowerCase(), C.lab, "", 1);
            for (const [s, dx, m] of [["‹", 8, -1], ["›", 3, 1]]) { b.put(b.w - dx, 1, s, C.val); b.click(b.w - dx - 2, 1, 5, 1, () => cal.month(m)); }
            "mo tu we th fr sa su".split(" ").forEach((s, i) => b.put(x + i * st, 3, K.padL(s, 3), C.low)); for (let i = 1; i <= n; i++) { const q = first + i - 1, D = new Date(Y, M, i, 12), t = Plans.key(D) === now, me = i === d.getDate(), cx = x + (q % 7) * st, y = 4 + Math.floor(q / 7), bg = t ? C.lab : me ? C.slab : ""; b.put(cx, y, K.padL(i, 3) + (Plans.of(D).some(p => !p.done) ? "•" : " "), t ? C.ink : q % 7 > 4 ? C.dim : C.val, bg, t); b.click(cx, y, st, 1, () => { cal.day = D; cal.row = -1; }); } b.click(0, 0, b.w, 10, () => {}, k => cal.month(k > 0 ? -1 : 1));
            const L = Plans.of(d), T = 12, room = Math.max(1, b.h - T - 2), left = L.filter(p => !p.done).length, head = Plans.key(d) === now ? "today" : Qt.formatDate(d, "dddd d MMMM").toLowerCase(); b.put(x, T - 1, head, C.lab, "", 1); if (L.length) { const s = left ? `${left} to do` : "all done"; b.put(b.w - 1 - s.length, T - 1, s, C.dim); }
            L.slice(0, room).forEach((t, i) => { const y = T + i, me = i === cal.row, bg = me ? C.hover : ""; if (me) b.fill(0, y, b.w, 1, bg); b.put(x, y, t.done ? "[x]" : "[ ]", t.done ? C.low : C.lab, bg); const e = t.t ? b.put(x + 4, y, K.h12(t.t), C.dim, bg) + 1 : x + 4; b.put(e, y, K.fit(t.s, b.w - e - 1), t.done ? C.low : C.val, bg); b.click(0, y, b.w, 1, () => Plans.tick(d, i)); });
            const y = T + Math.min(L.length, room); if (cal.typing) { const e = b.put(x, y, K.clean(cal.typed).slice(-(b.w - x - 2)), C.val); b.put(e, y, " ", C.ink, C.lab); if (!cal.typed) b.put(x + 2, y, "2pm what to do", C.dim); } else if (!L.length) b.put(x, y, "Nothing planned", C.dim); b.put(x, b.h - 1, "a", C.lab); b.put(x + 2, b.h - 1, "add", C.dim); b.click(x, b.h - 1, 5, 1, () => cal.key("a"));
        },
        // the cover (see `art`) or a record, the title beside it, the time below
        music: b => {
            const C = K.C, p = win.player, r = win.artRows, cw = r * 2.5, x = cw + 4, w = b.w - x - 1; if (!art.ready) win.record(b, 1, 1, cw, r, !!p); if (!p) { b.put(x, 1, "Nothing is playing", C.dim); return; }
            const len = p.length > 0 && p.length < 1e6 ? p.length : 0, pos = Math.max(0, p.position || 0); let y = 1; if (w > 8) { for (const l of K.wrap(p.trackTitle || "Unknown", w, 4)) b.put(x, y++, l, C.lab, "", 1); y++; for (const l of K.wrap(p.trackArtist || "", w, 3)) b.put(x, y++, l, C.val); for (const l of K.wrap(p.trackAlbum || "", w, 2)) b.put(x, y++, l, C.dim); if (y < r) b.put(x, r, K.fit((p.identity || "").toLowerCase(), w), C.low); }
            const Y = r + 2, gw = b.w - 2; if (len) { b.bars(1, Y, gw, pos / len * 100); b.click(1, Y, gw, 1, (btn, cx) => { if (p.canSeek) p.position = len * (cx + .5) / gw; }); b.put(1, Y + 1, P.clock(pos), C.val); const e = P.clock(len); b.put(b.w - 1 - e.length, Y + 1, e, C.dim); }
            const parts = [["prev", () => p.previous()], [p.isPlaying ? "pause" : "play ", () => p.togglePlaying()], ["next", () => p.next()]]; let q = Math.floor((b.w - 19) / 2); for (const [t, fn] of parts) { b.put(q, Y + 1, t, C.val); b.click(q, Y + 1, t.length, 1, fn); q += t.length + 3; }
        }
    })
    // the left side of the CPU and GPU panels: a big percentage and what else there is to say
    function number(b, v, L) { const e = b.big(1, 1, Math.max(0, Math.round(v))); b.put(e + 1, 5, "%", K.C.val); L.filter(q => q[1]).forEach(([n, a], i) => { b.put(1, 7 + i, n, K.C.dim); b.put(7, 7 + i, a, K.C.val); }); }
    // how far back a graph goes: a reading every 2 seconds, two to a cell
    function past(b, x, y, w) { const m = Math.round(w * 4 / 60); b.put(x, y, m + " min ago", K.C.low); b.put(x + w - 3, y, "now", K.C.low); }
    function table(b, order, value, least) {
        const C = K.C, w = b.w, bat = Sys.watts >= 0.5, right = bat ? 25 : 17, nw = Math.min(24, Math.floor(w * .3)), gw = w - nw - right - 3, L = Procs.progs.slice().sort(order).slice(0, b.h - 2), top = Math.max(least, ...L.map(value));
        b.put(1, 1, "name", C.low); b.put(w - 15, 1, "cpu%", C.low); b.put(w - 4, 1, "mem", C.low); if (bat) b.put(w - 25, 1, "about W", C.low);
        L.forEach((p, i) => { const y = i + 2, k = Math.round(value(p) / top * gw), hot = i === 0; b.put(1, y, K.fit(p.name, nw - 2), p.off ? C.dim : hot ? C.lab : C.val, "", hot); for (let j = 0; j < k; j++) b.put(nw + j, y, "▌", K.level((j + 1) / gw * 130)); b.put(w - 17, y, K.padL(p.cpu.toFixed(1), 6), p.cpu > 50 ? C.lab : C.val); b.put(w - 8, y, K.padL(P.size(p.mem), 7), C.val); if (bat) b.put(w - 25, y, K.padL(Procs.watts(p).toFixed(1), 7), C.dim); });
    }
    // a record in dots, for songs without a cover and for silence
    function record(b, x, y, w, h, on) {
        const R = h * 10 - 2, dot = [[1, 8], [2, 16], [4, 32], [64, 128]];
        for (let j = 0; j < h; j++) for (let i = 0; i < w; i++) {
            let bits = 0; for (let v = 0; v < 4; v++) for (let u = 0; u < 2; u++) { const r = Math.hypot((i * 2 + u + .5) * 4 - w * 4, (j * 4 + v + .5) * 5 - h * 10) / R; if (r < 1 && r > .05 && (r < .3 || r > .37 && Math.floor((1 - r) * 25) % 3 !== 2)) bits |= dot[v][u]; } if (!bits) continue;
            const dx = (i + .5) * 8 - w * 4, dy = (j + .5) * 20 - h * 10, light = Math.abs(Math.sin(Math.atan2(dy, dx) + .7)) < .3;      // two opposite beams of light on the grooves
            b.put(x + i, y + j, String.fromCharCode(0x2800 + bits), Math.hypot(dx, dy) / R < .33 ? K.C.dim : light ? on ? "#9a9a9a" : "#6e6e6e" : on ? "#5e5e5e" : "#3a3a3a");
        }
    }
    readonly property var tags: ({ clock: "today", week: "next 7 days", processes: "processes by cpu", largest: "processes by memory" })
    name: K.title(tags[kind] || kind); on: g.activeFocus && g.Window.active
    onOnChanged: g.redraw()
    Grid {
        id: g; x: 16; y: 20; width: win.width - 32; height: win.height - 40; theme: Conf.theme; glow: Conf.fx; paint: b => { const f = win.draws[win.kind]; if (f) f(b); }
        Keys.onPressed: e => {
            const p = host.pop || (win.kind === "weather" ? wx : null), N = { [Qt.Key_Escape]: "Escape", [Qt.Key_Return]: "Enter", [Qt.Key_Enter]: "Enter", [Qt.Key_Tab]: "Tab", [Qt.Key_Backspace]: "Backspace", [Qt.Key_Delete]: "Delete", [Qt.Key_Up]: "Up", [Qt.Key_Down]: "Down", [Qt.Key_Left]: "Left", [Qt.Key_Right]: "Right", [Qt.Key_Home]: "Home", [Qt.Key_End]: "End" }; if (win.kind === "music" && win.player && e.text === " ") { win.player.togglePlaying(); return; } if (!p || (e.modifiers & Qt.MetaModifier)) return;
            if ((e.modifiers & Qt.ControlModifier) && e.key >= Qt.Key_A && e.key <= Qt.Key_Z) { if (p.ctrl && e.key !== Qt.Key_F) p.ctrl(String.fromCharCode(e.key).toLowerCase()); } else { const k = N[e.key] || e.text; if (k) p.key(k); } g.redraw(); e.accepted = true;
        }
    }
    // the album cover in blocks as big as the dots of the graphs, in the greys (or the hue) of the theme
    readonly property int artRows: Math.max(3, Math.min(18, g.rows - 4))
    Item {
        id: art
        readonly property bool ready: win.kind === "music" && !!win.player && pic.status === Image.Ready
        visible: ready; x: g.x + 8; y: g.y + 20; width: win.artRows * 20; height: width
        Image { id: pic; anchors.fill: parent; asynchronous: true; source: win.kind === "music" && win.player ? win.player.trackArtUrl || "" : ""; sourceSize.width: win.artRows * 4; sourceSize.height: win.artRows * 4; fillMode: Image.PreserveAspectCrop; smooth: false; onStatusChanged: g.redraw()
            layer.enabled: true; layer.smooth: false; layer.effect: MultiEffect { saturation: -1; contrast: .12; colorization: Conf.theme === "mono" ? 0 : .85; colorizationColor: K.tone(K.C.lab, Conf.theme) } }
        Image { anchors.fill: parent; visible: Conf.fx; source: "../engine/scan.png"; fillMode: Image.Tile; smooth: false }
    }
    MouseArea { anchors.fill: parent; z: 1; acceptedButtons: Qt.AllButtons; onPressed: m => { g.forceActiveFocus(); m.accepted = false; } }
}
