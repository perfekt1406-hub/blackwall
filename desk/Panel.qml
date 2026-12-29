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
    Connections { target: Procs; enabled: win.seen && win.procs; function onLooked() { g.redraw(); } }
    Timer { interval: 3000; running: win.seen && win.kind === "processes"; repeat: true; triggeredOnStart: true; onTriggered: Procs.look() }
    readonly property bool procs: kind === "processes" || kind === "running" || kind === "cpu"
    // the day chosen in the calendar is the one in the to-do list, and the other way round
    Connections { target: cal; enabled: win.kind === "calendar" || win.kind === "todo"; function onDayChanged() { if (Plans.key(Plans.shown) !== Plans.key(cal.day)) Plans.shown = cal.day; } }
    Connections { target: Plans; enabled: win.kind === "calendar" || win.kind === "todo"; function onShownChanged() { if (Plans.key(cal.day) !== Plans.key(Plans.shown)) { cal.day = Plans.shown; cal.row = -1; g.redraw(); } } }
    Connections { target: Jobs; enabled: win.kind === "running"; function onChanged() { g.redraw(); } }
    // ---- today
    SystemClock { id: clk; precision: SystemClock.Minutes; onDateChanged: if (["clock", "calendar", "todo"].includes(win.kind)) g.redraw() }
    Connections { target: Plans; enabled: ["clock", "calendar", "todo"].includes(win.kind); function onDaysChanged() { g.redraw(); } }
    // ---- disks
    property var disks: []
    Process { id: df; command: ["sh", "-c", "df -B1 --output=target,size,used -x tmpfs -x devtmpfs -x efivarfs -x overlay -x squashfs | tail -n +2"]; stdout: StdioCollector { onStreamFinished: { const L = [], had = {}; for (const l of text.split("\n")) { const m = /^(.+?)\s+(\d+)\s+(\d+)$/.exec(l.trim()); if (m && +m[2] > 1e9 && !had[m[2] + m[3]]) { had[m[2] + m[3]] = 1; L.push({ n: m[1], size: +m[2], used: +m[3] }); } } win.disks = L; g.redraw(); } } }
    Timer { interval: 60000; running: win.seen && win.kind === "disks"; repeat: true; triggeredOnStart: true; onTriggered: df.running = true }
    // ---- notes, weather, calendar: the pop-ups' own code, drawn into this window
    QtObject { id: host; property var pop: win.kind === "notes" ? note : win.kind === "calendar" || win.kind === "todo" ? cal : null; property var at: ({}); function redraw() { g.redraw(); } function close() {} function show(w) {} }
    Note { id: note; host: host }
    Calendar { id: cal; host: host }
    Weather { id: wx; host: host }
    Component.onCompleted: { if (kind === "notes") note.open(); if (kind === "calendar" || kind === "todo") cal.open(); }
    Component.onDestruction: if (kind === "notes") note.closed()
    // the list of notes comes a moment after the start: then the newest one, not an empty page
    Connections { target: Notes; enabled: win.kind === "notes"; function onChanged() { if (!note.path && !note.dirty && Notes.files.length && note.doc.text().replace(/^#+\s*$/, "") === "") note.load(Notes.files[0].path); g.redraw(); } }
    Connections { target: Wx; enabled: win.kind === "weather"; function onGotChanged() { g.redraw(); } function onFailedChanged() { g.redraw(); } }
    Timer { interval: 20000; running: win.seen && win.kind === "weather"; repeat: true; onTriggered: g.redraw() }
    // ---- music
    readonly property var player: { const L = Mpris.players.values; return L.find(p => p.isPlaying) || L[0] || null; }
    readonly property string song: player ? [player.trackTitle, player.trackArtist, player.trackAlbum, player.isPlaying, player.length].join("|") : ""
    onSongChanged: if (kind === "music") g.redraw()
    Timer { interval: 1000; running: win.seen && win.kind === "music" && !!win.player && win.player.isPlaying; repeat: true; onTriggered: { win.player.positionChanged(); g.redraw(); } }
    readonly property var draws: ({
        cpu: b => {
            const C = K.C, n = Math.max(1, Sys.cores.length), cw = Math.max(1, Math.min(6, Math.floor((b.w - 1) / n) - 1)), ch = Math.max(3, Math.floor(b.h * .32)), y = b.h - ch - 1, [H, step] = win.back("cpu", b.w);
            win.number(b, Sys.cpu, 2, 1, [["temp", Sys.tmp > 0 ? Math.round(Sys.tmp) + "°" : ""], ["cores", String(n)], ["up", Procs.uptime > 0 ? P.span(Procs.uptime) : ""]]);
            b.graph(1, 7, b.w - 2, y - 9, H); win.past(b, 1, y - 2, b.w - 2, step);
            Sys.cores.forEach((v, i) => { const x = 1 + i * (cw + 1); for (let j = 0; j < ch; j++) b.put(x, y + j, "⣿".repeat(cw), "w.08"); b.graph(x, y, cw, ch, Array(cw * 2).fill(Math.max(v, 3)), 100); b.put(x + Math.floor((cw - 1) / 2), b.h - 1, String(i), v > 50 ? C.lab : C.dim); });
        },
        // the one to watch while something trains
        gpu: b => {
            const lw = b.w > 100 ? 38 : 0, gw = b.w - lw - 1, [H, step] = win.back("gpu", gw);
            if (lw) win.number(b, Sys.gpu, 3, 2, [["temp", Sys.nvTmp > 0 ? Math.round(Sys.nvTmp) + "°" : ""], ["power", Sys.nvW > 0 ? Math.round(Sys.nvW) + " W" : ""], ["memory", Sys.nvAll > 0 ? `${Sys.nvUsed.toFixed(1)} of ${Sys.nvAll.toFixed(1)}G` : ""]]);
            b.graph(lw, 1, gw, b.h - 3, H); win.past(b, lw, b.h - 1, gw, step);
        },
        // what has been going for a while, and what it said last
        running: b => {
            const C = K.C, J = Jobs.list, j = J[0]; if (!j) { b.put(1, 1, "Nothing long is running", C.val); b.put(1, 3, "Programs from a terminal that stay busy", C.dim); b.put(1, 4, "for 5 minutes show up here by themselves.", C.dim); return; }
            const e = b.big(1, 1, P.hm(j.secs)) + 4, w = b.w - e - 1, since = Qt.formatTime(new Date(Date.now() - j.secs * 1000), "HH:mm"); let y = 1; for (const l of K.wrap(j.name, w, 2)) b.put(e, y++, l, C.lab, "", 1); b.put(e, y++, (j.off ? "paused, " : "") + "since " + K.h12(since), C.val);
            const g = Procs.progs.find(p => p.name === j.name); if (g) b.put(e, y++, `cpu ${Math.round(g.cpu)}%, ${P.size(g.mem)}`, C.dim); y = 7; if (j.line) for (const l of K.wrap(j.line, b.w - 2, 2)) b.put(1, y++, l, C.val);
            J.slice(1, 1 + b.h - y - 1).forEach((q, i) => { const t = P.hm(q.secs); b.put(1, y + 1 + i, K.fit(q.name, b.w - 10), C.val); b.put(b.w - 1 - t.length, y + 1 + i, t, C.dim); });
        },
        memory: b => {
            const C = K.C, r = Sys.ram, w = b.w - 2; if (!r.all) return;
            const block = (y, n, used, all, soft) => { const t = `${used.toFixed(1)} of ${all.toFixed(1)}G`, a = Math.round(used / all * w), c = Math.min(w, a + Math.round(soft / all * w)); b.put(b.put(1, y, n, C.dim) + 1, y, Math.round(used / all * 100) + "%", C.lab, "", 1); b.put(b.w - 1 - t.length, y, t, C.val); for (let j = 0; j < 2; j++) for (let i = 0; i < w; i++) b.put(1 + i, y + 1 + j, "▌", i < a ? K.level((i + 1) / w * 130) : i < c ? "w.30" : "w.13"); };
            block(1, "RAM", r.used, r.all, r.cache); let y = 5; if (Sys.nvAll > 0) { block(y, "video memory", Sys.nvUsed, Sys.nvAll, 0); y += 4; }
            if (r.swap > 0) { const s = `${r.swapped.toFixed(1)} of ${r.swap.toFixed(1)}G`; b.put(1, y, "swap", C.dim); b.meter(8, y, w - 9 - s.length, r.swapped / r.swap * 100); b.put(b.w - 1 - s.length, y, s, C.val); y += 2; }
            if (y < b.h) b.put(1, y, `cache ${r.cache.toFixed(1)}G, free ${r.free.toFixed(1)}G`, C.dim);
        },
        // down stands on the line, up hangs from it
        network: b => {
            const C = K.C, a = Math.ceil((b.h - 3) * .6), z = b.h - 3 - a, top = k => Math.max(1e5, ...Sys.hist[k].slice(-b.w * 2)), pair = (y, n, v, m, mv) => { const e = b.put(1, y, n, C.dim) + 1; b.put(e, y, v, C.lab, "", 1); if (mv) { b.put(b.w - 1 - mv.length, y, mv, C.val); b.put(b.w - 2 - mv.length - m.length, y, m, C.dim); } };
            b.graph(0, 2, b.w, a, Sys.hist.down, top("down")); b.graph(0, 2 + a, b.w, z, Sys.hist.up, top("up"), "#6e6e6e", true);
            pair(1, "down", P.rate(Sys.down) + "/s", "highest", P.rate(top("down")) + "/s"); pair(b.h - 1, "up", P.rate(Sys.up) + "/s", "today", Web.usedToday > 0 ? P.size(Web.usedToday) : "");
        },
        disks: b => {
            const C = K.C, L = win.disks, x = 1 + Math.min(16, Math.max(6, ...L.map(d => d.n.length))) + 2; if (!L.length) b.put(1, 1, "Looking", C.dim);
            L.slice(0, b.h - 1).forEach((d, i) => { const v = d.used / d.size * 100, q = Math.round(v) + "%", t = `${P.size(d.size - d.used)} free`, y = 1 + i; b.put(1, y, K.fit(d.n, x - 3), C.val); b.meter(x, y, b.w - x - 21, v); b.put(b.w - 18, y, K.padL(q, 4), v > 90 ? C.lab : C.val, "", v > 90); b.put(b.w - 1 - t.length, y, t, C.dim); });
        },
        processes: b => {
            const C = K.C, w = b.w, bat = Sys.watts >= 0.5, right = bat ? 25 : 17, nw = Math.min(26, w - right - 12), gw = w - nw - right - 2, L = Procs.progs.slice().sort((p, q) => q.cpu - p.cpu || q.mem - p.mem).slice(0, b.h - 2), top = Math.max(25, ...L.map(p => p.cpu));
            b.fill(0, 1, w, 1, C.slab); for (const [x, s] of [[1, "name"], [w - 15, "cpu%"], [w - 4, "mem"], bat ? [w - 25, "about W"] : null].filter(Boolean)) b.put(x, 1, s, C.lab, C.slab, 1);
            L.forEach((p, i) => { const y = i + 2, k = Math.round(p.cpu / top * gw); b.put(1, y, K.fit(p.name, nw - 2), p.off || p.cpu < .1 ? C.dim : C.val); for (let j = 0; j < k; j++) b.put(nw + j, y, "▌", K.level((j + 1) / gw * 130)); b.put(w - 17, y, K.padL(p.cpu.toFixed(1), 6), p.cpu > 50 ? C.lab : p.cpu < .1 ? C.low : C.val); b.put(w - 8, y, K.padL(P.size(p.mem), 7), C.dim); if (bat) b.put(w - 25, y, K.padL(Procs.watts(p).toFixed(1), 7), p.cpu < .1 ? C.low : C.dim); });
        },
        weather: b => wx.strip(b),
        clock: b => {
            const C = K.C, d = clk.date, [t, ap] = K.h12(Qt.formatTime(d, "HH:mm")).split(" "), big = b.w >= 62 && b.h >= 12, y = b.h > 14 ? 2 : 1, e = big ? b.big(1, y, t, C.lab, b.w >= 78 ? 5 : 4, 2) : b.big(1, 1, t); !big ? b.put(e + 1, 5, ap, C.val) : b.w - 3 > e ? b.put(b.w - 3, y + 9, ap, C.val) : b.put(e - 2, y + 10, ap, C.val);
            b.put(1, b.h - 1, Qt.formatDate(d, "dddd d MMMM").toLowerCase(), C.val, "", 1);
            const hm = Qt.formatTime(d, "HH:mm"), n = Plans.of(d).find(p => !p.done && p.t > hm); if (n) { const s = K.fit(`${K.h12(n.t)} ${n.s}`, b.w - 28); b.put(b.w - 1 - s.length, b.h - 1, s, C.dim); }
        },
        // one long page to write on, the other notes at its foot; in a wide window beside it, with enough of each to read
        notes: b => {
            const C = K.C, on = win.on, L = note.seen(), side = b.w > 110, foot = !side && b.h > 34 && L.length > 1 ? Math.min(L.length * 3, Math.floor(b.h * .32)) : 0, mw = Math.min(84, b.w - (side ? 58 : 2)), X = side ? 1 : Math.max(1, Math.floor((b.w - mw) / 2)), at = Math.max(0, L.findIndex(f => f.path === note.path)), end = b.h - 2;
            note.body(b, X, 1, mw, foot ? end - foot - 3 : b.h - 3, on, true); b.hints(X, b.h - 1, [["^n", "new"], ["^d", "delete"], ["^z", "undelete"]]); const words = (note.doc.text().match(/[^\s#*\[\]-]+/g) || []).length + " words"; b.put(X + mw - words.length, b.h - 1, words, C.low);
            const x = side ? X + mw + 5 : X, w = side ? b.w - x : mw + 1, stop = side ? b.h - 3 : end, most = side ? 4 : 1, top = Math.max(0, at - (side ? Math.floor((b.h - 3) / 6) : Math.floor(foot / 3)) + 1); if (!side && !foot) return; let y = side ? 1 : end - foot;
            if (side) { for (let j = 1; j < b.h; j++) b.put(x - 3, j, "│", "w.14"); b.put(x, b.h - 1, "+", C.lab); b.put(x + 2, b.h - 1, "new note", C.val); b.click(x, b.h - 1, 12, 1, () => note.fresh()); if (!L.length) b.put(x, 1, "No notes yet", C.dim); } else b.put(X, y - 2, "─".repeat(mw), "w.14");
            for (const f of L.slice(top)) { const me = f.path === note.path, d = Qt.formatDate(new Date(f.at), "d MMM"), t = Notes.text(f.path), lines = String(t).split("\n").filter(l => l.trim()).slice(1, 1 + most); if (y + lines.length > stop) break; if (me) b.fill(x - 1, y, w + 1, 1, C.slab); b.put(x, y, K.fit(E.name(t), w - 9), me ? C.lab : C.val, me ? C.slab : "", 1); b.put(x + w - 1 - d.length, y, d, C.dim, me ? C.slab : ""); lines.forEach((l, i) => b.put(x, y + 1 + i, K.fit(l.trim(), w - 1), C.dim)); b.click(x - 1, y, w + 1, lines.length + 1, () => note.load(f.path)); y += lines.length + 2; }
        },
        calendar: b => {
            const C = K.C, d = cal.day, Y = d.getFullYear(), M = d.getMonth(), first = (new Date(Y, M, 1).getDay() + 6) % 7, n = new Date(Y, M + 1, 0).getDate(), now = Plans.key(new Date()), st = Math.max(4, Math.min(8, Math.floor((b.w - 3) / 7))), x = 1; b.put(x, 1, Qt.formatDate(d, "MMMM yyyy").toLowerCase(), C.lab, "", 1);
            for (const [s, dx, m] of [["‹", 9, -1], ["›", 4, 1]]) { b.put(b.w - dx, 1, s, C.val); b.click(b.w - dx - 2, 1, 4, 1, () => cal.month(m)); }
            // with room enough a wall calendar: what is planned stands on its day, days gone by are dim
            const wall = b.w >= 60 && b.h >= 16, cw = wall ? Math.floor((b.w - 1) / 7) : st, brief = s => { let o = ""; for (const p of s.split(" ")) { if ((o + " " + p).trim().length > cw - 2) break; o = (o + " " + p).trim(); } return o || K.fit(s, cw - 2); };
            "mo tu we th fr sa su".split(" ").forEach((s, i) => b.put(x + i * cw, 3, wall ? s : K.padL(s, 3), C.low));
            for (let i = 1; i <= n; i++) {
                const q = first + i - 1, D = new Date(Y, M, i, 12), key = Plans.key(D), t = key === now, me = i === d.getDate(), cx = x + (q % 7) * cw, y = wall ? 5 + Math.floor(q / 7) * 2 : 4 + Math.floor(q / 7), bg = t ? C.lab : me ? C.slab : "", L = Plans.of(D).filter(p => !p.done);
                if (wall) { if (bg) b.fill(cx - 1, y, cw - 1, 2, bg); b.put(cx, y, String(i), t ? C.ink : key < now ? C.low : q % 7 > 4 ? C.dim : C.val, bg, t || L.length > 0); if (L.length > 1) b.put(cx + cw - 4, y, "+" + (L.length - 1), t ? C.ink : C.dim, bg); if (L.length) b.put(cx, y + 1, brief(L[0].s), t ? C.ink : C.dim, bg); }
                else b.put(cx, y, K.padL(i, 3) + (L.length ? "•" : " "), t ? C.ink : q % 7 > 4 ? C.dim : C.val, bg, t);
                b.click(cx, y, cw, wall ? 2 : 1, () => { cal.day = D; cal.row = -1; });
            }
            b.click(0, 0, b.w, b.h - 1, () => {}, k => cal.month(k > 0 ? -1 : 1)); if (cal.typing) win.typing(b, x, b.h - 1, b.w - 2);
        },
        // the day chosen in the calendar, then everything planned after it
        todo: b => {
            const C = K.C, d = cal.day, x = 1, W = b.w - 2, key0 = Plans.key(d), t0 = new Date(), say = D => { const n = Math.round((new Date(D.getFullYear(), D.getMonth(), D.getDate()) - new Date(t0.getFullYear(), t0.getMonth(), t0.getDate())) / 864e5); return n === 0 ? "today" : n === 1 ? "tomorrow" : Qt.formatDate(D, n > 1 && n < 7 ? "dddd" : "ddd d MMM").toLowerCase(); };
            const later = Object.keys(Plans.days).filter(k => k > key0 && Plans.days[k].some(p => !p.done)).sort().map(k => { const [y, m, q] = k.split("-"); return new Date(+y, m - 1, +q, 12); }), last = b.h - 2; let y = 1;
            const row = (D, t, i, first) => { const mine = Plans.key(D) === key0, me = mine && i === cal.row, bg = me ? C.hover : ""; if (me) b.fill(0, y, b.w, 1, bg); if (first) b.put(x, y, say(D), mine ? C.lab : C.val, bg, mine); b.put(x + 11, y, t.done ? "[x]" : "[ ]", t.done ? C.low : C.lab, bg); const e = t.t ? b.put(x + 15, y, K.h12(t.t), t.done ? C.low : C.dim, bg) + 1 : x + 15; b.put(e, y, K.fit(t.s, x + W - e), t.done ? C.low : C.val, bg); b.click(x, y, W, 1, () => Plans.tick(D, i)); y++; };
            const L = Plans.of(d); L.forEach((t, i) => { if (y <= last) row(d, t, i, i === 0); }); if (!L.length) { b.put(x, y, say(d), C.lab, "", 1); b.put(x + 11, y++, "Nothing planned", C.dim); }
            for (const D of later) { let first = true; Plans.of(D).forEach((t, i) => { if (!t.done && y <= last) { row(D, t, i, first); first = false; } }); if (y > last) break; }
            if (cal.typing) win.typing(b, x, b.h - 1, W); else { b.put(x, b.h - 1, "a", C.lab); b.put(x + 2, b.h - 1, "add", C.dim); b.click(x, b.h - 1, 5, 1, () => cal.key("a")); }
        },
        // the cover (see `art`) or a record, the title beside it, the time below
        music: b => {
            const C = K.C, p = win.player, r = win.artRows, cw = r * 2.5, tall = win.portrait; if (!art.ready) win.record(b, 1, 1, cw, r, !!p); const x = tall ? 1 : cw + 4, w = b.w - x - 1; if (!p) { b.put(x, tall ? r + 2 : 1, "Nothing is playing", C.dim); return; }
            const len = p.length > 0 && p.length < 1e6 ? p.length : 0, pos = Math.max(0, p.position || 0), app = (p.identity || "").toLowerCase(); let y = 1;
            if (tall) { b.put(1, r + 2, K.fit(p.trackTitle || "Unknown", w - app.length - 2), C.lab, "", 1); b.put(b.w - 1 - app.length, r + 2, app, C.low); const a = K.fit(p.trackArtist || "", w), e = a ? b.put(1, r + 3, a, C.val) + 2 : 1; if (b.w - 1 - e > 6) b.put(e, r + 3, K.fit(p.trackAlbum || "", b.w - 1 - e), C.dim); }
            else if (w > 8) { for (const l of K.wrap(p.trackTitle || "Unknown", w, 4)) b.put(x, y++, l, C.lab, "", 1); y++; for (const l of K.wrap(p.trackArtist || "", w, 3)) b.put(x, y++, l, C.val); for (const l of K.wrap(p.trackAlbum || "", w, 2)) b.put(x, y++, l, C.dim); if (y < r) b.put(x, r, K.fit(app, w), C.low); }
            const Y = r + (tall ? 5 : 2), gw = b.w - 2; if (len) { b.bars(1, Y, gw, pos / len * 100); b.click(1, Y, gw, 1, (btn, cx) => { if (p.canSeek) p.position = len * (cx + .5) / gw; }); b.put(1, Y + 1, P.clock(pos), C.val); const e = P.clock(len); b.put(b.w - 1 - e.length, Y + 1, e, C.dim); }
            const parts = [["prev", () => p.previous()], [p.isPlaying ? "pause" : "play ", () => p.togglePlaying()], ["next", () => p.next()]]; let q = Math.floor((b.w - 19) / 2); for (const [t, fn] of parts) { b.put(q, Y + 1, t, C.val); b.click(q, Y + 1, t.length, 1, fn); q += t.length + 3; }
        }
    })
    // a big percentage and what else there is to say
    function number(b, v, bw, bh, L) { const e = b.big(1, 1, Math.max(0, Math.round(v)), K.C.lab, bw, bh), y = 5 * bh; b.put(e + 1, y, "%", K.C.val); L.filter(q => q[1]).forEach(([n, a], i) => { const x = bh > 1 ? 1 : e + 6, yy = bh > 1 ? y + 2 + i : 1 + i; b.put(x, yy, n, K.C.dim); b.put(x + 7, yy, a, K.C.val); }); }
    // the last hours in steps of 20 seconds once there is enough of them, before that every reading (2 seconds)
    function back(k, w) { const A = Sys.slow[k]; return A.length > 90 ? [A, 20] : [Sys.hist[k], 2]; }
    function typing(b, x, y, w) { const s = K.clean(cal.typed), e = b.put(x, y, s.slice(-(w - 2)), K.C.val); b.put(e, y, " ", K.C.ink, K.C.lab); if (!cal.typed) b.put(x + 2, y, "2pm what to do", K.C.dim); }
    // how far back a graph goes, two readings to a cell
    function past(b, x, y, w, step) { const m = Math.round(w * 2 * step / 60); b.put(x, y, (m < 90 ? m + " min" : (m / 60).toFixed(1).replace(".0", "") + " h") + " ago", K.C.low); b.put(x + w - 3, y, "now", K.C.low); }
    // a record in dots, for songs without a cover and for silence
    function record(b, x, y, w, h, on) {
        const R = h * 10 - 2, dot = [[1, 8], [2, 16], [4, 32], [64, 128]];
        for (let j = 0; j < h; j++) for (let i = 0; i < w; i++) {
            let bits = 0; for (let v = 0; v < 4; v++) for (let u = 0; u < 2; u++) { const r = Math.hypot((i * 2 + u + .5) * 4 - w * 4, (j * 4 + v + .5) * 5 - h * 10) / R; if (r < 1 && r > .05 && (r < .3 || r > .37 && Math.floor((1 - r) * 25) % 3 !== 2)) bits |= dot[v][u]; } if (!bits) continue;
            const dx = (i + .5) * 8 - w * 4, dy = (j + .5) * 20 - h * 10, light = Math.abs(Math.sin(Math.atan2(dy, dx) + .7)) < .3;      // two opposite beams of light on the grooves
            b.put(x + i, y + j, String.fromCharCode(0x2800 + bits), Math.hypot(dx, dy) / R < .33 ? K.C.dim : light ? on ? "#9a9a9a" : "#6e6e6e" : on ? "#5e5e5e" : "#3a3a3a");
        }
    }
    title: kind === "notes" && note.path ? "~/Notes/" + note.path.split("/").pop() : kind === "cpu" ? Sys.cpuName : kind === "gpu" ? Sys.gpuName : kind === "processes" ? Procs.progs.length + " running" : ""
    name: K.title(kind === "todo" ? "to do" : kind); on: g.activeFocus && g.Window.active
    onOnChanged: g.redraw()
    Grid {
        id: g; x: 16; y: 20; width: win.width - 32; height: win.height - 40; theme: Conf.theme; glow: Conf.fx; paint: b => { const f = win.draws[win.kind]; if (f) f(b); }
        Keys.onPressed: e => {
            const p = host.pop || (win.kind === "weather" ? wx : null), N = { [Qt.Key_Escape]: "Escape", [Qt.Key_Return]: "Enter", [Qt.Key_Enter]: "Enter", [Qt.Key_Tab]: "Tab", [Qt.Key_Backspace]: "Backspace", [Qt.Key_Delete]: "Delete", [Qt.Key_Up]: "Up", [Qt.Key_Down]: "Down", [Qt.Key_Left]: "Left", [Qt.Key_Right]: "Right", [Qt.Key_Home]: "Home", [Qt.Key_End]: "End" }; if (win.kind === "music" && win.player && e.text === " ") { win.player.togglePlaying(); return; } if (!p || (e.modifiers & Qt.MetaModifier)) return;
            if ((e.modifiers & Qt.ControlModifier) && e.key >= Qt.Key_A && e.key <= Qt.Key_Z) { if (p.ctrl && e.key !== Qt.Key_F) p.ctrl(String.fromCharCode(e.key).toLowerCase()); } else { const k = N[e.key] || e.text; if (k) p.key(k); } g.redraw(); e.accepted = true;
        }
    }
    // the album cover in blocks as big as the dots of the graphs, in the greys (or the hue) of the theme
    // in an upright window it fills the width and the title goes under it
    readonly property bool portrait: g.cols < 100 && g.rows >= 27 && g.rows - 7 >= (g.cols - 24) / 2.5
    readonly property int artRows: 2 * Math.floor(Math.max(4, portrait ? Math.min(g.rows - 7, (g.cols - 2) / 2.5) : Math.min(18, g.rows - 4, (g.cols - 24) / 2.5)) / 2)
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
