import QtQuick
import Quickshell
import Quickshell.Wayland
import "../engine"
import "../engine/Cells.js" as K
import "../core"

PanelWindow {
    id: win
    readonly property int wide: 48
    function high(t) { return acts(t).length || t.bar >= 0 ? 6 : 5; }
    function acts(t) { return t.n ? t.n.actions.filter(a => a.identifier !== "default" && a.text).slice(0, 3) : []; }
    readonly property var list: Noti.toasts
    property var panes: []
    anchors { top: true; right: true } property int aside: 0             // room for the side panel
    margins { top: 20; right: 8 + aside }
    exclusionMode: ExclusionMode.Ignore; color: "transparent"; visible: list.length > 0
    implicitWidth: wide * 8; implicitHeight: Math.max(1, list.reduce((n, t) => n + high(t), 0)) * 20
    WlrLayershell.namespace: "tui-pop"; WlrLayershell.layer: WlrLayer.Overlay
    onListChanged: grid.redraw()
    Repeater { model: win.panes; Glass { required property var modelData; x: modelData.x * 8 + 4; y: modelData.y * 20 + 9; width: modelData.w * 8 - 8; height: modelData.h * 20 - 19; dark: Math.max(0.3, Conf.dark - 0.14) } }
    Grid {
        id: grid; anchors.fill: parent; theme: Conf.theme; glow: Conf.fx
        paint: b => {
            const C = K.C, w = win.wide; let y = 0; const ps = [];
            for (const t of win.list) {
                const h = win.high(t), A = win.acts(t); ps.push({ x: 0, y: y, w: w, h: h }); b.box(0, y, w, h, K.fit(t.app, 24), "now", t.urgent, true); b.click(0, y, w, h, btn => { if (btn === Qt.LeftButton) Noti.openIt(t); else Noti.drop([t.id]); });
                if (t.urgent) for (let j = 1; j < h - 1; j++) b.put(0, y + j, "█", C.lab);
                b.put(3, y + 1, K.fit(t.head || t.body, w - 6), C.lab, "", 1); if (t.head) b.put(3, y + 2, K.fit(t.body, w - 6), C.val);
                if (t.bar >= 0 && !A.length) { b.bars(3, y + 4, w - 12, t.bar); b.put(w - 7, y + 4, K.padL(Math.round(t.bar), 3) + "%", C.val); }
                let x = 3; for (const a of A) { const s = " " + K.fit(a.text, 14) + " "; if (x + s.length > w - 2) break; b.put(x, y + 4, s, C.lab, C.slab); b.click(x, y + 4, s.length, 1, () => { a.invoke(); Noti.drop([t.id]); }); x += s.length + 2; }
                y += h;
            }
            win.panes = ps;
        }
    }
    function text() { grid.draw(); const L = []; if (visible && grid.buf) for (let y = 0; y < grid.buf.h; y++) L.push(grid.buf.text(y)); return L.join("\n"); }
    function clickAt(x, y, btn) { const r = grid.buf ? grid.buf.at(x, y, false) : null; if (r) r.fn(btn, x - r.x); return !!r; }
}
