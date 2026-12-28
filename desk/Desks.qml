// Desktops 4 (system) and 5 (daily): fixed panels, laid out as in the mockup. They are part of the desktop, not windows,
// so nothing closes, moves or resizes them; bin/hypr.lua sends windows opened there to the last other desktop.
import QtQuick
import Quickshell
import Quickshell.Wayland
import "../core"

PanelWindow {
    id: win
    anchors { top: true; bottom: true; left: true; right: true }
    color: "transparent"; visible: Wins.panels
    WlrLayershell.namespace: "tui-frame"; WlrLayershell.layer: WlrLayer.Bottom; WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand
    // in cells; a tile's glass ends 2 cells and 1 row before the next one starts
    readonly property int w: Math.floor(width / 8) - 2
    readonly property int h: Math.floor(height / 20) - 1
    function tiles(ws) {
        if (ws === 4) { const c = Math.floor(h * .42), m = Math.floor(w * .62), l = Math.floor(w / 2); return [["cpu", 0, 0, m, c], ["memory", m, 0, w - m, c], ["processes", 0, c, l, h - c], ["network", l, c, w - l, h - c - 7], ["disks", l, h - 7, w - l, 7]]; }
        const l = Math.floor(w / 2), t = Math.floor(h * .55); return [["notes", 0, 0, l, h], ["weather", l, 0, w - l, t], ["calendar", l, t, 44, h - t], ["music", l + 44, t, w - l - 44, h - t]];
    }
    component Desk: Repeater {
        property int ws
        model: Conf.desks ? win.tiles(ws).map(t => t[0]) : []
        Panel { required property string modelData; required property int index; readonly property var t: win.tiles(parent.ws)[index]; kind: modelData; seen: Wins.panels && Wins.ws === parent.ws; visible: seen; x: (t[1] + 2) * 8; y: (t[2] + 1) * 20; width: (t[3] - 2) * 8; height: (t[4] - 1) * 20 }
    }
    Item { property int ws: 4; anchors.fill: parent; Desk { ws: 4 } }
    Item { property int ws: 5; anchors.fill: parent; Desk { ws: 5 } }
}
