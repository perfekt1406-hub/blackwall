// A short tear when the desktop changes: strips of the new picture jump sideways three times, 22 ms each.
import QtQuick
import Quickshell
import Quickshell.Wayland
import "../core"

PanelWindow {
    id: win
    property int left: 0
    property var strips: []
    property bool armed: false
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore; color: "transparent"; visible: armed; mask: Region {}
    WlrLayershell.namespace: "tui-tear"; WlrLayershell.layer: WlrLayer.Overlay
    readonly property int ws: Wins.ws
    onWsChanged: if (Conf.fx && !Do.test) { left = 3; strips = []; armed = true; late.restart(); }
    Timer { id: late; interval: 250; onTriggered: { win.armed = false; win.strips = []; } }         // whatever happens, it is gone after a quarter second
    function step() { if (left-- <= 0) { armed = false; strips = []; return; } const H = Math.floor(height / 20), L = []; for (let i = 0; i < 4; i++) L.push({ y: Math.floor(Math.random() * H) * 20, h: (1 + Math.floor(Math.random() * 5)) * 20, dx: Math.round((Math.random() - .5) * 14) * 8, lit: Math.random() < .3 }); strips = L; beat.restart(); }
    Timer { id: beat; interval: 22; onTriggered: win.step() }
    ScreencopyView { id: shot; anchors.fill: parent; captureSource: win.armed ? win.screen : null; live: false; paintCursor: false; opacity: 0; onHasContentChanged: if (hasContent && win.armed) win.step() }
    Repeater { model: win.strips; Item { required property var modelData; y: modelData.y; width: win.width; height: modelData.h; clip: true
        ShaderEffectSource { x: parent.modelData.dx; width: win.width; height: parent.height; sourceItem: shot; sourceRect: Qt.rect(0, parent.modelData.y, win.width, parent.height) }
        Rectangle { anchors.fill: parent; color: "#ffffff"; opacity: 0.16; visible: parent.modelData.lit } } }
}
