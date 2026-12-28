// Volume, brightness and microphone: vertical bars, for a moment, never in the way of the mouse
import QtQuick
import Quickshell
import Quickshell.Wayland
import "../engine"
import "../engine/Cells.js" as K
import "../core"

PanelWindow {
    id: win
    property string kind: "volume"
    property string words: ""
    property bool shown: false
    property bool hush: false           // a menu that shows the same slider is open
    property bool armed: false          // the first values after the start are not changes
    anchors.bottom: true; margins.bottom: 100; exclusionMode: ExclusionMode.Ignore
    implicitWidth: 44 * 8; implicitHeight: 60; color: "transparent"; visible: shown; mask: Region {}
    WlrLayershell.namespace: "tui-pop"; WlrLayershell.layer: WlrLayer.Overlay
    function flash(k) { if (!armed || hush) return; hide.interval = 1500; kind = k; shown = true; hide.restart(); grid.redraw(); }
    Timer { id: hide; interval: 1500; onTriggered: win.shown = false }
    Timer { interval: 2500; running: true; onTriggered: win.armed = true }
    property int sinkId: Snd.sink ? Snd.sink.id : -1
    property real changed: 0
    onSinkIdChanged: changed = Date.now()      // another output is not a volume change
    Connections {
        target: Snd
        function onVolChanged() { if (Date.now() - win.changed > 400) win.flash("volume"); }
        function onMuteChanged() { if (Date.now() - win.changed > 400) win.flash("volume"); }
        function onMicChanged() { win.flash("microphone"); }
    }
    Connections { target: Do; function onSaid(text, bad) { win.words = text; win.kind = bad ? "problem" : "done"; win.shown = true; hide.interval = 3000; hide.restart(); grid.redraw(); } }
    Connections { target: Sys; function onBrightSet() { win.flash("brightness"); } }
    Rectangle { x: 4; y: 9; width: parent.width - 8; height: 41; color: K.pane(Conf.theme); opacity: Math.max(0.3, Conf.dark - 0.14) }
    Grid {
        id: grid; anchors.fill: parent; theme: Conf.theme
        paint: b => {
            const C = K.C; b.box(0, 0, 44, 3, win.kind, "", true, true); if (win.kind === "done" || win.kind === "problem") { b.put(3, 1, K.fit(win.words, 38), C.val); return; } if (win.kind === "microphone") { b.put(3, 1, Snd.mic ? "on" : "off", Snd.mic ? C.lab : C.dim, "", 1); return; }
            const v = win.kind === "brightness" ? Sys.bright : Snd.mute ? 0 : Snd.vol; b.bars(3, 1, 32, v); b.put(37, 1, v > 0 ? K.padL(v, 3) : "off", C.lab, "", 1);
        }
    }
}
