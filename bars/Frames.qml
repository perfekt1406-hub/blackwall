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
    property int aside: 0               // width of the side panel on this screen
    property bool hold: false           // the lock covers everything
    function where() { return `${face.visible ? face.away ? "away" : "home" : "hidden"} ${Math.round(face.x)} ${Math.round(face.y)}`; }       // for tests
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
        id: face
        visible: Wins.empty && !Wins.panels; x: 16 + ox; y: win.height - 240 + oy; width: 336; height: 180
        // 3 minutes without a key or the pointer while it is on screen: it drifts, and bounces off the edges like the DVD logo
        property real ox: 0                 // how far it is from its place
        property real oy: 0
        property int dx: 2
        property int dy: -2
        readonly property bool away: visible && rest.isIdle
        onAwayChanged: { back.stop(); if (away) { dx = 2; dy = -2; } else if (visible) back.start(); else ox = oy = 0; }
        function step() {
            const r = Math.max(-16, win.width - width - win.aside - 16), t = Math.min(20, 260 - win.height); ox += dx; oy += dy;
            if (ox <= -16) { ox = -16; dx = 2; } else if (ox >= r) { ox = r; dx = -2; }
            if (oy <= t) { oy = t; dy = 2; } else if (oy >= 20) { oy = 20; dy = -2; }
        }
        IdleMonitor { id: rest; enabled: face.visible && !win.hold; timeout: Do.test && +Quickshell.env("TUI_IDLE") || 180; respectInhibitors: false }
        Timer { interval: 33; running: face.away; repeat: true; onTriggered: face.step() }      // 60 pixels a second; 30 pictures a second are enough for that
        ParallelAnimation { id: back; NumberAnimation { target: face; property: "ox"; to: 0; duration: 500; easing.type: Easing.OutCubic } NumberAnimation { target: face; property: "oy"; to: 0; duration: 500; easing.type: Easing.OutCubic } }
        Glass { anchors.fill: parent }
        SystemClock { id: clk; precision: SystemClock.Minutes; onDateChanged: home.redraw() }
        Grid { id: home; anchors.fill: parent; theme: Conf.theme; glow: Conf.fx; paint: b => { let x = 2; const [t, ap] = K.h12(Qt.formatTime(clk.date, "HH:mm")).split(" "); for (const ch of t) { const n = ch === ":" ? 1 : 3; win.digits[ch].forEach((v, j) => { for (let i = 0; i < n; i++) if (v >> (n - 1 - i) & 1) b.fill(x + i * 2, 1 + j, 2, 1, K.C.lab); }); x += n * 2 + 2; } b.put(x, 5, ap, K.C.val); b.put(2, 7, Qt.formatDate(clk.date, "dddd d MMMM"), K.C.val); } }
    }
}
