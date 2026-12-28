import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Bluetooth
import Quickshell.Networking
import "../engine"
import "../engine/Cells.js" as K
import "../core"

PanelWindow {
    id: win
    property bool shown: false
    signal open(string what)
    anchors { top: true; bottom: true; right: true } margins { top: 20; bottom: 20; right: 16 }
    implicitWidth: 46 * 8; exclusiveZone: 46 * 8; color: "transparent"; visible: shown
    WlrLayershell.namespace: "tui-bar"
    readonly property var digits: ({ 0: [7,5,5,5,7], 1: [2,6,2,2,7], 2: [7,1,7,4,7], 3: [7,1,7,1,7], 4: [5,5,7,1,1], 5: [7,4,7,1,7], 6: [7,4,7,5,7], 7: [7,1,1,1,1], 8: [7,5,7,5,7], 9: [7,5,7,1,7], ":": [0,1,0,1,0] })
    readonly property var ad: Bluetooth.defaultAdapter
    readonly property var sw: [["wi-fi", Networking.wifiEnabled, () => Do.act("wifi " + (Networking.wifiEnabled ? "off" : "on"), () => Networking.wifiEnabled = !Networking.wifiEnabled)], ["bluetooth", !!ad && ad.enabled, () => { if (ad) Do.act("bt " + (ad.enabled ? "off" : "on"), () => ad.enabled = !ad.enabled); }], ["microphone", Snd.mic, () => Snd.toggleMic()], ["glow and scanlines", Conf.fx, () => Conf.fx = !Conf.fx], ["do not disturb", Noti.quiet, () => { if (Noti.quiet) Noti.quiet = false; else { Noti.quietTill = 0; Noti.quiet = true; } }]]
    readonly property string watch: sw.map(s => s[1]).join() + JSON.stringify(Plans.days)
    onWatchChanged: g.redraw()
    Connections { target: Noti; function onChanged() { g.redraw(); } }
    SystemClock { id: clk; precision: SystemClock.Seconds; enabled: win.shown; onDateChanged: g.redraw() }
    Glass { anchors.fill: parent }
    Grid {
        id: g; anchors.fill: parent; theme: Conf.theme; glow: Conf.fx
        paint: b => {
            const C = K.C, w = b.w, d = clk.date, kh = b.h > 50 ? 9 : 0, ch = 10, sh = 7, N = Noti.list, T = Plans.of(d), nh = Math.min(Math.max(1, N.length) * 2 + 2, Math.max(4, b.h - kh - ch - sh - Math.max(4, Math.min(8, T.length + 3)))), th = b.h - kh - nh - ch - sh; let y = 0;
            if (kh) { let x = 7; const [t, ap] = K.h12(Qt.formatTime(d, "HH:mm")).split(" "); for (const c of t) { const n = c === ":" ? 1 : 3; win.digits[c].forEach((v, j) => { for (let i = 0; i < n; i++) if (v >> (n - 1 - i) & 1) b.fill(x + i * 2, 1 + j, 2, 1, C.lab); }); x += n * 2 + 2; } b.put(x, 5, ap, C.val); for (let i = 0; i < 32; i++) b.put(7 + i, 7, "▌", i < d.getSeconds() / 60 * 32 ? C.lab : C.slab); y = kh; }
            b.box(0, y, w, nh, "notifications", N.length ? String(N.length) : ""); b.click(0, y, w, nh, () => win.open("notices")); if (!N.length) b.put(2, y + 1, "Nothing new", C.dim);
            N.slice(0, Math.floor((nh - 2) / 2)).forEach((n, i) => { b.put(2, y + 1 + i * 2, K.h12(Qt.formatTime(new Date(n.at), "HH:mm")), C.dim); const a = K.fit(K.title(n.app), 30); b.put(12, y + 1 + i * 2, n.urgent ? ` ${a} ` : a, n.urgent ? C.ink : C.lab, n.urgent ? C.lab : "", 1); b.put(12, y + 2 + i * 2, K.fit([n.head, n.body].filter(Boolean).join("  "), w - 14), C.val); b.click(1, y + 1 + i * 2, w - 2, 2, btn => { if (btn === Qt.LeftButton) Noti.openIt(n); else Noti.drop([n.id]); }); }); y += nh;
            const first = (new Date(d.getFullYear(), d.getMonth(), 1).getDay() + 6) % 7, n = new Date(d.getFullYear(), d.getMonth() + 1, 0).getDate(), gx = Math.floor((w - 34) / 2); b.box(0, y, w, ch, Qt.formatDate(d, "MMMM yyyy")); b.click(0, y, w, ch, () => win.open("calendar")); "mo tu we th fr sa su".split(" ").forEach((s, i) => b.put(gx + i * 5, y + 1, K.padL(s, 4), C.dim)); for (let i = 1; i <= n; i++) { const p = first + i - 1, t = i === d.getDate(); b.put(gx + (p % 7) * 5, y + 2 + Math.floor(p / 7), K.padL(i, 3) + (Plans.of(new Date(d.getFullYear(), d.getMonth(), i, 12)).some(q => !q.done) ? "•" : " "), t ? C.ink : p % 7 > 4 ? C.dim : C.val, t ? C.lab : "", t); } y += ch;
            b.box(0, y, w, th, "today", T.length ? `${T.filter(t => !t.done).length} left` : ""); if (!T.length) b.put(2, y + 1, "Nothing planned", C.dim); T.slice(0, th - 2).forEach((t, i) => { b.put(2, y + 1 + i, t.done ? "[x]" : "[ ]", t.done ? C.dim : C.lab); b.put(6, y + 1 + i, K.h12(t.t), C.dim); b.put(15, y + 1 + i, K.fit(t.s, w - 17), t.done ? C.dim : C.val); b.click(1, y + 1 + i, w - 2, 1, () => Plans.tick(d, i)); }); y += th;
            b.box(0, y, w, sh, "switches"); win.sw.forEach(([k, on, fn], i) => { b.put(2, y + 1 + i, k, C.val); b.put(w - 6, y + 1 + i, on ? " on " : " off", on ? C.ink : C.dim, on ? C.lab : "", on); b.click(1, y + 1 + i, w - 2, 1, fn); });
        }
    }
    function text() { g.draw(); const L = []; if (g.buf) for (let y = 0; y < g.buf.h; y++) L.push(g.buf.text(y)); return L.join("\n"); }
}
