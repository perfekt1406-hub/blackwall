pragma Singleton
// The windows on the shown desktop, with their places. Hyprland tells about most changes; sizes are looked up.
import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io

Singleton {
    id: s
    readonly property string sample: Quickshell.env("TUI_WINS") || ""        // tests: a file instead of Hyprland
    property var fake: ({ ws: 1, active: "", windows: [] })
    readonly property int ws: sample ? fake.ws : Hyprland.focusedWorkspace ? Hyprland.focusedWorkspace.id : 1
    readonly property var all: sample ? fake.windows : Hyprland.toplevels.values.map(t => t.lastIpcObject).filter(o => o && o.at && o.mapped !== false && !o.hidden && !dead.includes(o.address)).map(o => ({ id: o.address, x: o.at[0], y: o.at[1], w: o.size[0], h: o.size[1], ws: o.workspace ? o.workspace.id : 0, name: /quickshell/.test(o["class"]) ? o.title : o["class"] || o.initialClass || "", own: /quickshell/.test(o["class"]), title: /quickshell/.test(o["class"]) ? "" : o.title || "", last: o.focusHistoryID, float: !!o.floating, full: Number(o.fullscreen) > 0 }))
    // right after the start Quickshell does not know the focused window yet; Hyprland's own order does
    readonly property string active: { if (sample) return fake.active; const t = Hyprland.activeToplevel; if (t) return "0x" + String(t.address).replace(/^0x/, ""); const w = here.find(x => x.last === 0); return w ? w.id : ""; }
    readonly property string title: { const w = here.find(x => x.id === active); return w ? w.title : ""; }
    readonly property var here: all.filter(w => w.ws === ws)
    readonly property bool empty: here.length === 0
    readonly property string key: JSON.stringify([ws, active, here])
    // "org.kde.okular" -> "okular"
    function short(n) { const p = String(n).split(".").filter(Boolean); return (p.length > 2 ? p[p.length - 1] : String(n)).toLowerCase(); }
    readonly property bool panels: Conf.desks && (ws === 4 || ws === 5)      // these two hold the shell's own panels, no windows
    function nameOf(id) { if (Conf.desks && (id === 4 || id === 5)) return id === 4 ? "system" : "daily"; const w = all.find(x => x.ws === id); return !w ? "empty" : short(w.name); }
    property var dead: []
    Timer { interval: 3000; running: !s.sample; onTriggered: real.running = true }
    Process { id: real; command: ["hyprctl", "clients", "-j"]; stdout: StdioCollector { onStreamFinished: { try { const L = JSON.parse(text).map(o => o.address); s.dead = Hyprland.toplevels.values.map(t => t.lastIpcObject).filter(o => o && o.address && !L.includes(o.address)).map(o => o.address); } catch (e) {} } } }
    function look() { if (!sample) Hyprland.refreshToplevels(); }
    property real moved: 0
    onKeyChanged: moved = Date.now()
    Connections { target: Hyprland; enabled: !s.sample; function onRawEvent(e) { if (/window|workspace|fullscreen|float|group|monitor/.test(e.name)) { s.moved = Date.now(); soon.restart(); } } }
    Timer { id: soon; interval: 20; onTriggered: s.look() }
    // dragging an edge sends no event: look often while things move, rarely when they do not
    Timer { interval: Date.now() - s.moved < 1500 ? 50 : 400; running: !s.sample && !s.empty; repeat: true; onTriggered: { interval = Date.now() - s.moved < 1500 ? 50 : 400; s.look(); } }
    FileView { path: s.sample; watchChanges: true; blockLoading: true; printErrors: false; onFileChanged: reload(); onLoaded: { try { s.fake = JSON.parse(text()); } catch (e) {} } }
}
