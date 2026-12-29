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
    // One tall window at the side and the rest stacked beside it, each as big as what it has to say. In cells of a 1920 x 1200
    // screen (238 x 56), in the same proportions on others.
    function tiles(ws) {
        const X = v => Math.round(v / 238 * w), Y = v => Math.round(v / 56 * h), t = (n, x, y, x2, y2) => [n, X(x), Y(y), X(x2) - X(x), Y(y2) - Y(y)];
        if (ws === 5) return [t("notes", 0, 0, 104, 56), t("calendar", 104, 0, 238, 24), t("weather", 104, 24, 238, 39), t("music", 104, 39, 170, 56), t("clock", 170, 39, 238, 56)];
        const gpu = Sys.gpu >= 0, m = gpu ? 35 : 28; return [t("processes", 0, 0, 84, 56), t("cpu", 84, 0, 238, gpu ? 21 : m)].concat(gpu ? [t("gpu", 84, 21, 238, m)] : [], [t("memory", 84, m, 144, 56), t("network", 144, m, 238, gpu ? 47 : 44), t("disks", 144, gpu ? 47 : 44, 238, 56)]);
    }
    component Desk: Repeater {
        property int ws
        model: Conf.desks ? win.tiles(ws).map(t => t[0]) : []
        Panel { required property string modelData; required property int index; readonly property var t: win.tiles(parent.ws)[index]; kind: modelData; seen: Wins.panels && Wins.ws === parent.ws; visible: seen; x: (t[1] + 2) * 8; y: (t[2] + 1) * 20; width: (t[3] - 2) * 8; height: (t[4] - 1) * 20 }
    }
    Item { property int ws: 4; anchors.fill: parent; Desk { ws: 4 } }
    Item { property int ws: 5; anchors.fill: parent; Desk { ws: 5 } }
}
