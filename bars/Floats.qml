import QtQuick
import Quickshell
import Quickshell.Wayland
import "../engine"
import "../engine/Cells.js" as K
import "../core"

PanelWindow {
    id: win
    readonly property var list: Wins.here.some(w => w.full) ? [] : Wins.here.filter(w => w.float && w.w > 160 && w.h > 80 && (w.name || w.title))
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore; color: "transparent"; visible: list.length > 0; mask: Region {}
    WlrLayershell.namespace: "tui-float"; WlrLayershell.layer: WlrLayer.Top
    Repeater {
        model: ScriptModel { values: win.list; objectProp: "id" }
        Item {
            id: f
            required property var modelData
            readonly property bool on: modelData.id === Wins.active
            x: modelData.x - win.screen.x - 4; y: modelData.y - win.screen.y - 4; width: modelData.w + 8; height: modelData.h + 8
            Rectangle { anchors.fill: parent; color: "transparent"; border.width: 1; border.color: K.tone(f.on ? "#b8b8b8" : "#6e6e6e", Conf.theme) }
            Grid { x: 24; y: -20; height: 20; width: Math.min(f.width - 32, (n.length + 2) * 8); readonly property string n: K.fit(K.title(Wins.short(f.modelData.name || f.modelData.title)), 30); theme: Conf.theme; property string k: n + f.on; onKChanged: redraw(); paint: b => b.put(0, 0, " " + n + " ", f.on ? K.C.ink : K.C.val, f.on ? K.C.lab : "#2a2a2a", 1) }
        }
    }
}
