// Under the windows: one pane of glass per tiled window, 2 cells wider and 1 row higher on every side, with the corner
// marks and the name. The gaps in bin/hypr.lua leave exactly that room. On an empty desktop: the time.
import QtQuick
import Quickshell
import Quickshell.Wayland
import "../engine"
import "../engine/Cells.js" as K
import "../core"

PanelWindow {
    id: win
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore; color: "transparent"; mask: Region {}
    WlrLayershell.namespace: "tui-frame"; WlrLayershell.layer: WlrLayer.Bottom
    readonly property var digits: ({ 0: [7,5,5,5,7], 1: [2,6,2,2,7], 2: [7,1,7,4,7], 3: [7,1,7,1,7], 4: [5,5,7,1,1], 5: [7,4,7,1,7], 6: [7,4,7,5,7], 7: [7,1,1,1,1], 8: [7,5,7,5,7], 9: [7,5,7,1,7], ":": [0,1,0,1,0] })
    // a maximized window covers the others: only that one gets glass
    readonly property var list: Wins.here.some(w => w.full) ? Wins.here.filter(w => w.full) : Wins.here.filter(w => !w.float)
    Repeater {
        model: ScriptModel { values: win.list; objectProp: "id" }
        Item {
            id: f
            required property var modelData
            readonly property bool on: modelData.id === Wins.active
            readonly property color line: K.tone(on ? "#b8b8b8" : "w.30", Conf.theme)
            x: modelData.x - win.screen.x - 16; y: modelData.y - win.screen.y - 20; width: modelData.w + 32; height: modelData.h + 40
            Glass { anchors.fill: parent }
            // corner marks: 3 cells across, the line in the middle of its cell as the box characters have it
            component Bar1: Rectangle { color: f.line }
            Bar1 { x: 4; y: 10; width: 20; height: 1 } Bar1 { x: 4; y: 10; width: 1; height: 10 }
            Bar1 { x: f.width - 24; y: 10; width: 20; height: 1 } Bar1 { x: f.width - 5; y: 10; width: 1; height: 10 }
            Bar1 { x: 4; y: f.height - 10; width: 20; height: 1 } Bar1 { x: 4; y: f.height - 20; width: 1; height: 10 }
            Bar1 { x: f.width - 24; y: f.height - 10; width: 20; height: 1 } Bar1 { x: f.width - 5; y: f.height - 20; width: 1; height: 10 }
            Grid {
                x: 32; width: Math.max(8, f.width - 64); height: 20; theme: Conf.theme; glow: Conf.fx
                property string k: f.modelData.name + f.modelData.title + f.on; onKChanged: redraw()
                paint: b => { const C = K.C, n = K.fit(K.title(Wins.short(f.modelData.name)), Math.max(3, b.w - 4)), t = K.fit(f.modelData.title, Math.max(0, Math.min(60, b.w - n.length - 12))); b.put(0, 0, " " + n + " ", f.on ? C.ink : C.val, f.on ? C.lab : C.slab, 1); if (t.length > 3 && t.toLowerCase() !== n) b.put(b.w - t.length - 4, 0, t, C.dim); }
            }
        }
    }
    Item {
        visible: Wins.empty; x: 16; y: win.height - 240; width: 304; height: 180
        Glass { anchors.fill: parent }
        SystemClock { id: clk; precision: SystemClock.Minutes; onDateChanged: home.redraw() }
        Grid { id: home; anchors.fill: parent; theme: Conf.theme; glow: Conf.fx; paint: b => { let x = 2; for (const ch of Qt.formatTime(clk.date, "HH:mm")) { const n = ch === ":" ? 1 : 3; win.digits[ch].forEach((v, j) => { for (let i = 0; i < n; i++) if (v >> (n - 1 - i) & 1) b.fill(x + i * 2, 1 + j, 2, 1, K.C.lab); }); x += n * 2 + 2; } b.put(2, 7, Qt.formatDate(clk.date, "dddd d MMMM"), K.C.val); } }
    }
}
