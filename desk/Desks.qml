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
    // the parts of a 1920 x 1200 screen, in the same proportions on others. Without a reading for the graphics the CPU takes their place
    function tiles(ws) {
        if (ws === 4) { const a = Math.round(h * .375), c = Math.round(h * .27), y = a + c, z = h - y, gpu = Sys.gpu >= 0, m = gpu ? Math.round(w * .66) : w, t = Math.round(w / 3), half = Math.floor(w / 2);
            return [["cpu", 0, 0, m, a]].concat(gpu ? [["gpu", m, 0, w - m, a]] : [], [["memory", 0, a, t, c], ["network", t, a, t, c], ["disks", 2 * t, a, w - 2 * t, c], ["processes", 0, y, half, z], ["largest", half, y, w - half, z]]); }
        const k = Math.round(h * .24), y = h - k, l = Math.round(w * .295), r = Math.round(w * .31), c = Math.max(16, Math.round(y * .37)), q = 20;
        return [["clock", 0, 0, l, c], ["calendar", 0, c, l, y - c], ["notes", l, 0, w - l - r, y], ["weather", w - r, 0, r, q], ["music", w - r, q, r, y - q], ["week", 0, y, w, k]];
    }
    component Desk: Repeater {
        property int ws
        model: Conf.desks ? win.tiles(ws).map(t => t[0]) : []
        Panel { required property string modelData; required property int index; readonly property var t: win.tiles(parent.ws)[index]; kind: modelData; seen: Wins.panels && Wins.ws === parent.ws; visible: seen; x: (t[1] + 2) * 8; y: (t[2] + 1) * 20; width: (t[3] - 2) * 8; height: (t[4] - 1) * 20 }
    }
    Item { property int ws: 4; anchors.fill: parent; Desk { ws: 4 } }
    Item { property int ws: 5; anchors.fill: parent; Desk { ws: 5 } }
}
