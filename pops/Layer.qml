// The full-screen, see-through window every pop-up is drawn in. Only the pop-up itself has glass; a click beside it closes it.
import QtQuick
import Quickshell
import Quickshell.Wayland
import "../engine"
import "../engine/Cells.js" as K
import "../core"

PanelWindow {
    id: win
    property string mode: ""
    property var at: ({})
    property string typed: ""
    signal wantLock()
    signal wantShot(string how)
    readonly property var pops: ({ sound: sound, wifi: wifi, bluetooth: blue, battery: battery, tray: tray, top: top, power: power, note: note, clipboard: clip, notices: notices, calendar: cal, run: run, jobs: jobs, weather: weather, record: record, walls: walls, settings: settings })
    readonly property var pop: pops[mode] || null
    readonly property var menus: ["jobs", "tray", "wifi", "bluetooth", "sound", "battery"]
    property var panes: []
    property string paneKey: ""
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore; color: "transparent"; visible: mode !== ""
    mask: Region { y: 20; width: win.width; height: win.height - 60 }       // the two lines stay clickable
    WlrLayershell.namespace: "tui-pop"; WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: mode !== "" ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    function show(what) { let by = ""; if (what === "topmem") { what = "top"; by = "mem"; } else if (what === "top") by = "cpu"; if (!pops[what]) return false; if (pop && mode !== what) pop.closed(); if (by) top.by = by; mode = what; pop.sel = 0; pop.asked = ""; pop.open(); redraw(); return true; }
    function toggle(what) { if (mode === (what === "topmem" ? "top" : what)) close(); else return show(what); return true; }
    function close() { const p = pop; mode = ""; if (p) p.closed(); }
    Component.onDestruction: if (pop) pop.closed()
    function nextMenu(d) { const i = menus.indexOf(mode); if (i >= 0) show(menus[(i + d + menus.length) % menus.length]); }
    function redraw() { grid.redraw(); }
    function press(k) { if (!pop) return; if (!pop.key(k) && k === "Escape") close(); redraw(); }
    function ctrl(k) { if (pop && pop.ctrl) pop.ctrl(k); redraw(); }
    function text() { grid.draw(); if (!pop || !grid.buf) return ""; const L = []; for (let y = 0; y < grid.buf.h; y++) { const t = grid.buf.text(y).replace(/ +$/, ""); if (t) L.push(t); } return L.join("\n"); }
    function clickAt(x, y) { const r = grid.buf ? grid.buf.at(x, y, false) : null; if (r) r.fn(Qt.LeftButton, x - r.x); redraw(); return !!r; }
    function wheelAt(x, y, n) { const r = grid.buf ? grid.buf.at(x, y, true) : null; if (r) r.wheel(n); redraw(); return !!r; }
    Sound { id: sound; host: win } Wifi { id: wifi; host: win } Blue { id: blue; host: win } Battery { id: battery; host: win } Tray { id: tray; host: win } Top { id: top; host: win } Power { id: power; host: win } Note { id: note; host: win } Clip { id: clip; host: win } Notices { id: notices; host: win } Calendar { id: cal; host: win } Run { id: run; host: win } JobList { id: jobs; host: win } Weather { id: weather; host: win } Record { id: record; host: win } Walls { id: walls; host: win } Settings { id: settings; host: win }
    Repeater { model: win.panes; Item { id: pn; required property var modelData; readonly property bool im: !!modelData.img; x: modelData.x * 8 + (im ? 0 : 4); y: modelData.y * 20 + (im ? 0 : 9); width: modelData.w * 8 - (im ? 0 : 8); height: modelData.h * 20 - (im ? 0 : 19)
        Glass { anchors.fill: parent; visible: !pn.im; dark: Math.max(0.3, Conf.dark - 0.14) }
        Image { anchors.fill: parent; visible: pn.im; opacity: pn.modelData.dim ? 0.55 : 1; asynchronous: true; fillMode: Image.PreserveAspectCrop; sourceSize.width: 400; source: pn.im ? "file://" + encodeURI(pn.modelData.img).replace(/#/g, "%23").replace(/\?/g, "%3F") : "" } } }
    Grid {
        id: grid; anchors.fill: parent; theme: Conf.theme; focus: true ; glow: Conf.fx
        paint: b => { b.click(0, 0, b.w, b.h, () => win.close()); if (win.pop) win.pop.draw(b); const k = JSON.stringify(b.panes); if (k !== win.paneKey) { win.paneKey = k; win.panes = b.panes; } }
        Keys.onPressed: e => {
            const N = { [Qt.Key_Escape]: "Escape", [Qt.Key_Return]: "Enter", [Qt.Key_Enter]: "Enter", [Qt.Key_Tab]: "Tab", [Qt.Key_Backtab]: "Backtab", [Qt.Key_Backspace]: "Backspace", [Qt.Key_Delete]: "Delete", [Qt.Key_Up]: "Up", [Qt.Key_Down]: "Down", [Qt.Key_Left]: "Left", [Qt.Key_Right]: "Right", [Qt.Key_Home]: "Home", [Qt.Key_End]: "End" };
            const k = N[e.key] || ((e.modifiers & (Qt.ControlModifier | Qt.AltModifier | Qt.MetaModifier)) ? "" : e.text); if ((e.modifiers & Qt.ControlModifier) && e.key >= Qt.Key_A && e.key <= Qt.Key_Z) win.ctrl(String.fromCharCode(e.key).toLowerCase()); else if (k) win.press(k); e.accepted = true;
        }
    }
}
