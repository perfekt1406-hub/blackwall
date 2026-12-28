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
        Frame {
            required property var modelData
            name: K.title(Wins.short(modelData.name)); title: modelData.title; on: modelData.id === Wins.active
            x: modelData.x - win.screen.x - 16; y: modelData.y - win.screen.y - 20; width: modelData.w + 32; height: modelData.h + 40
        }
    }
    Item {
        visible: Wins.empty && !Wins.panels; x: 16; y: win.height - 240; width: 336; height: 180
        Glass { anchors.fill: parent }
        SystemClock { id: clk; precision: SystemClock.Minutes; onDateChanged: home.redraw() }
        Grid { id: home; anchors.fill: parent; theme: Conf.theme; glow: Conf.fx; paint: b => { let x = 2; const [t, ap] = K.h12(Qt.formatTime(clk.date, "HH:mm")).split(" "); for (const ch of t) { const n = ch === ":" ? 1 : 3; win.digits[ch].forEach((v, j) => { for (let i = 0; i < n; i++) if (v >> (n - 1 - i) & 1) b.fill(x + i * 2, 1 + j, 2, 1, K.C.lab); }); x += n * 2 + 2; } b.put(x, 5, ap, K.C.val); b.put(2, 7, Qt.formatDate(clk.date, "dddd d MMMM"), K.C.val); } }
    }
}
