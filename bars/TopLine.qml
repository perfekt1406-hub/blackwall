import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Services.Mpris
import "../engine"
import "../engine/Cells.js" as K
import "../core"
import "../core/Parse.js" as P

PanelWindow {
    id: win
    signal open(string what)
    anchors { top: true; left: true; right: true }
    implicitHeight: 20; exclusiveZone: 20; color: "transparent"
    WlrLayershell.namespace: "tui-bar"
    readonly property var player: { const L = Mpris.players.values; return L.find(p => p.isPlaying) || null; }
    Rectangle { anchors.fill: parent; color: K.pane(Conf.theme); opacity: Conf.dark }
    SystemClock { id: clk; precision: SystemClock.Seconds; onDateChanged: grid.redraw() }
    Connections { target: Sys; function onTick() { grid.redraw(); } }
    Grid {
        id: grid; anchors.fill: parent; theme: Conf.theme
        paint: b => {
            const C = K.C, W = b.w, wideEnough = W > 170; let x = 0;
            const q = (n, v, k, what) => {
                const h = Sys.hist[k], up = h.length > 5 && h[h.length - 1] >= h[h.length - 6], x0 = x;
                x = b.put(x, 0, " " + n + " ", C.lab, C.slab, 1) + 1; x = b.put(x, 0, v, C.val) + 1; x = b.put(x, 0, up ? "▲" : "▼", up ? C.lab : C.dim) + 1;
                if (wideEnough) { b.put(x, 0, "⣀".repeat(10), C.slab); b.graph(x, 0, 10, 1, h, k === "down" ? Math.max(1e6, ...h.slice(-20)) : 100, "#a6a6a6"); x += 10; }
                b.click(x0, 0, x - x0, 1, () => win.open(what)); x += 2;
            };
            q("CPU", K.padL(Math.round(Sys.cpu), 2) + "%", "cpu", "top");
            if (Sys.gpu >= 0) q("GPU", K.padL(Math.round(Sys.gpu), 2) + "%", "gpu", "top");
            q("MEM", Sys.memUsed.toFixed(1) + "G", "mem", "topmem");
            if (W > 130) q("NET", K.padL(P.rate(Sys.down), 5), "down", "wifi");
            if (Sys.hot) q("TMP", Math.round(Sys.tmp) + "°", "tmp", "top");
            const t = Qt.formatDateTime(clk.date, "ddd d MMM  HH:mm:ss"); let r = W - t.length - 2; b.put(r, 0, " " + t + " ", C.ink, C.lab, 1); b.click(r, 0, t.length + 2, 1, () => win.open("calendar"));
            if (Wx.w && r - x > 40) { const s = `${Wx.w.temp}° ${Wx.w.sky}`; r -= s.length + 3; b.put(r, 0, s, C.val); b.click(r, 0, s.length, 1, () => win.open("weather")); }
            if (Rec.on) { const s = ` rec ${P.clock((Date.now() - Rec.since) / 1000)} `; r -= s.length + 2; b.put(r, 0, s, C.ink, C.lab, 1); b.click(r, 0, s.length, 1, () => Rec.stop()); }
            const p = win.player; if (p) { const s = K.fit([p.trackArtist, p.trackTitle].filter(Boolean).join("  "), Math.min(60, r - x - 5)); if (s.length > 6) { r -= s.length + 3; b.put(r, 0, s, C.dim); b.click(r, 0, s.length, 1, () => p.togglePlaying(), n => n > 0 ? p.previous() : p.next()); } }
        }
    }
}
