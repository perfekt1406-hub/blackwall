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
    // Read from the top left. System is watched from afar while something heavy runs: the graphics first. Daily is for a look
    // or a long evening of notes: one long page at the left, the time and the weather at the top, the cover as the picture.
    // In cells of a 1920 x 1200
    // screen (238 x 56), in the same proportions on others.
    function tiles(ws) {
        const X = v => Math.round(v / 238 * w), Y = v => Math.round(v / 56 * h), t = (n, x, y, x2, y2) => [n, X(x), Y(y), X(x2) - X(x), Y(y2) - Y(y)];
        if (ws === 5) return [t("notes", 0, 0, 72, 56), t("clock", 72, 0, 160, 18), t("calendar", 72, 18, 160, 38), t("todo", 72, 38, 160, 56), t("weather", 160, 0, 238, 18), t("music", 160, 18, 238, 56)];
        const side = [t("running", 148, 0, 238, 15), t("memory", 148, 15, 238, 31), t("network", 148, 31, 238, 45), t("disks", 148, 45, 238, 56)];
        return (Sys.gpu >= 0 ? [t("gpu", 0, 0, 148, 26), t("cpu", 0, 26, 91, 56), t("processes", 91, 26, 148, 56)] : [t("cpu", 0, 0, 148, 30), t("processes", 0, 30, 148, 56)]).concat(side);
    }
    component Desk: Repeater {
        property int ws
        model: Conf.desks ? win.tiles(ws).map(t => t[0]) : []
        Panel { required property string modelData; required property int index; readonly property var t: win.tiles(parent.ws)[index]; kind: modelData; seen: Wins.panels && Wins.ws === parent.ws; visible: seen; x: (t[1] + 2) * 8; y: (t[2] + 1) * 20; width: (t[3] - 2) * 8; height: (t[4] - 1) * 20 }
    }
    Item { property int ws: 4; anchors.fill: parent; Desk { ws: 4 } }
    Item { property int ws: 5; anchors.fill: parent; Desk { ws: 5 } }
}
