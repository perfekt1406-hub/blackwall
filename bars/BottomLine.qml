import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Bluetooth
import Quickshell.Networking
import Quickshell.Services.SystemTray
import Quickshell.Wayland
import "../engine"
import "../engine/Cells.js" as K
import "../core"
import "../core/Parse.js" as P

PanelWindow {
    id: win
    property string opened: ""
    property var at: ({})               // where each item starts, for the menu above it
    signal open(string what)
    anchors { bottom: true; left: true; right: true }
    implicitHeight: 20; exclusiveZone: 20; color: "transparent"
    WlrLayershell.namespace: "tui-bar"
    readonly property int vol: Snd.vol
    readonly property bool mute: Snd.mute
    readonly property var wifi: { for (const d of Networking.devices.values) if (d.type === DeviceType.Wifi) return d; return null; }
    readonly property var net: { if (!wifi) return null; for (const n of wifi.networks.values) if (n.connected) return n; return null; }
    readonly property var headset: { for (const d of Bluetooth.devices.values) if (d.connected) return d; return null; }
    readonly property bool btOn: !!Bluetooth.defaultAdapter && Bluetooth.defaultAdapter.enabled
    readonly property var spaces: { const L = Hyprland.workspaces.values.filter(w => w.id > 0).map(w => ({ id: w.id, on: w.focused, urgent: w.urgent })); return L.sort((a, b) => a.id - b.id); }
    readonly property string head: Hyprland.activeToplevel ? Hyprland.activeToplevel.title : ""
    readonly property string watch: [Jobs.list.map(j => j.id + Math.floor(j.secs / 60)).join(), Web.dead, vol, mute, Snd.mic, Sys.bright, wifi ? 1 : 0, net ? net.name + Math.round(net.signalStrength * 20) : "", headset ? headset.name : "", btOn, JSON.stringify(spaces), head, Noti.list.length, Noti.quiet, Sys.batPct, Sys.batLeft, Sys.plugged, SystemTray.items.values.length, opened].join("|")
    onWatchChanged: grid.redraw()
    function items() {
        const L = [], J = Jobs.list; if (J.length) L.push(["job", (J.length > 1 ? J.length + "  " : "") + P.hm(J[0].secs), "jobs", null]);
        if (SystemTray.items.values.length) L.push(["tray", String(SystemTray.items.values.length), "tray", null]);
        if (wifi) L.push(["wifi", !Networking.wifiEnabled ? "off" : net ? K.fit(Do.test ? "home" : net.name, 16) + " " + (Web.dead ? "no internet" : Math.round(net.signalStrength * 100) + "%") : "not connected", "wifi", null]);
        if (Bluetooth.defaultAdapter) L.push(["bt", headset ? K.fit(headset.name, 14) : btOn ? "on" : "off", "bluetooth", null]);
        if (vol >= 0) L.push(["vol", mute || !vol ? "off" : String(vol), "sound", n => Snd.step(n)]);
        if (Snd.hasMic && !Snd.mic) L.push(["mic", "off", "sound", null]);
        if (Sys.bright >= 0) L.push(["lcd", String(Sys.bright), "battery", n => Sys.setBright(Sys.bright + n * 5)]);
        if (Sys.hasBat) L.push(["bat", Sys.batPct + "%" + (Sys.plugged ? " +" : Sys.batLeft ? " " + P.hm(Sys.batLeft) : ""), "battery", null]);
        L.push([Noti.quiet ? "quiet" : "new", String(Noti.list.length), "notices", null]); return L;
    }
    Rectangle { anchors.fill: parent; color: K.pane(Conf.theme); opacity: Conf.dark }
    Grid {
        id: grid; anchors.fill: parent; theme: Conf.theme
        paint: b => {
            const C = K.C; let x = 0;
            for (const s of win.spaces) { const t = " " + s.id + " "; b.click(x, 0, t.length, 1, () => Do.act("workspace " + s.id, () => Hyprland.dispatch(`hl.dsp.focus({ workspace = ${s.id} })`))); x = b.put(x, 0, t, s.on ? C.ink : s.urgent ? C.lab : C.dim, s.on ? C.lab : s.urgent ? C.slab : "", s.on || s.urgent); }
            let L = win.items(); const len = () => L.reduce((n, i) => n + i[0].length + i[1].length + 4, 0);
            while (L.length > 1 && b.w - len() < x + 12) L.shift();     // too narrow: the left ones go first, battery and volume stay
            let r = b.w - len(); const start = r, where = {};
            for (const [k, v, m, wheel] of L) { const x0 = r, on = win.opened === m && k !== "lcd" && k !== "mic"; if (k !== "lcd" && k !== "mic") where[m] = x0; if (on) b.fill(x0 - 1, 0, k.length + v.length + 3, 1, C.lab); r = b.put(r, 0, k + " ", on ? C.ink : C.dim, on ? C.lab : ""); r = b.put(r, 0, v, on ? C.ink : C.val, on ? C.lab : "", on); b.click(x0 - 1, 0, r - x0 + 2, 1, () => win.open(m), wheel); r += 3; }
            win.at = where; b.put(x + 2, 0, K.fit(K.title(win.head), start - x - 5), C.val);
        }
    }
}
