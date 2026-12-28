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
    property string typed: ""           // what the launcher has typed so far: it is written in the last row
    property string word: ""
    property bool wordBad: false
    Connections { target: Do; function onSaid(text, bad) { win.word = text; win.wordBad = bad; quiet.restart(); grid.redraw(); } }
    Timer { id: quiet; interval: 4000; onTriggered: { win.word = ""; grid.redraw(); } }
    onTypedChanged: grid.redraw()
    readonly property var modes: ({ "": "NORMAL", run: "COMMAND", note: "INSERT" })
    property var at: ({})               // where each item starts, for the menu above it
    signal open(string what)
    anchors { bottom: true; left: true; right: true }
    implicitHeight: 40; exclusiveZone: 40; color: "transparent"
    WlrLayershell.namespace: "tui-bar"
    readonly property int vol: Snd.vol
    readonly property bool mute: Snd.mute
    readonly property var wifi: { for (const d of Networking.devices.values) if (d.type === DeviceType.Wifi) return d; return null; }
    readonly property var net: { if (!wifi) return null; for (const n of wifi.networks.values) if (n.connected) return n; return null; }
    readonly property var headset: { for (const d of Bluetooth.devices.values) if (d.connected) return d; return null; }
    readonly property bool btOn: !!Bluetooth.defaultAdapter && Bluetooth.defaultAdapter.enabled
    readonly property var spaces: { const L = Hyprland.workspaces.values.filter(w => w.id > 0).map(w => ({ id: w.id, on: w.focused, urgent: w.urgent })); return L.sort((a, b) => a.id - b.id); }
    readonly property string head: Hyprland.activeToplevel ? Hyprland.activeToplevel.title : ""
    readonly property string watch: [Wins.key, Jobs.list.map(j => j.id + Math.floor(j.secs / 60)).join(), Web.dead, vol, mute, Snd.mic, Sys.bright, wifi ? 1 : 0, net ? net.name + Math.round(net.signalStrength * 20) : "", headset ? headset.name : "", btOn, JSON.stringify(spaces), head, Noti.list.length, Noti.quiet, Sys.batPct, Sys.batLeft, Sys.plugged, SystemTray.items.values.length, opened].join("|")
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
    Glass { anchors.fill: parent }
    Grid {
        id: grid; anchors.fill: parent; theme: Conf.theme; glow: Conf.fx
        paint: b => {
            const C = K.C; let x = b.put(0, 0, " " + (win.modes[win.opened] || win.opened.toUpperCase()) + " ", C.ink, C.lab, 1) + 1;
            const ids = [1, 2, 3, 4, 5, 6].concat(win.spaces.map(s => s.id).filter(i => i > 6)), names = b.w > 150;
            for (const id of ids) { const s = win.spaces.find(q => q.id === id), on = Wins.ws === id, hot = !!s && s.urgent, t = names ? ` ${id} ${K.fit(Wins.nameOf(id), 12)} ` : ` ${id} `; b.click(x, 0, t.length, 1, () => Do.act("workspace " + id, () => Hyprland.dispatch(`hl.dsp.focus({ workspace = ${id} })`))); x = b.put(x, 0, t, on || hot ? C.lab : C.dim, on ? "w.22" : hot ? C.slab : "", on || hot); }
            let L = win.items(); const len = () => L.reduce((n, i) => n + i[0].length + i[1].length + 4, 0);
            while (L.length > 1 && b.w - len() < x + 12) L.shift();     // too narrow: the left ones go first, battery and volume stay
            let r = b.w - len(); const start = r, where = {};
            for (const [k, v, m, wheel] of L) { const x0 = r, on = win.opened === m && k !== "lcd" && k !== "mic"; if (k !== "lcd" && k !== "mic") where[m] = x0; if (on) b.fill(x0 - 1, 0, k.length + v.length + 3, 1, C.lab); r = b.put(r, 0, k + " ", on ? C.ink : C.dim, on ? C.lab : ""); r = b.put(r, 0, v, on ? C.ink : C.val, on ? C.lab : "", on); b.click(x0 - 1, 0, r - x0 + 2, 1, () => win.open(m), wheel); r += 3; }
            win.at = where; b.put(x + 2, 0, K.fit(K.title(Wins.title || win.head), start - x - 5), C.val);
            // the last row: what is being typed, a message, or the keys
            if (win.opened === "run") { const e = b.put(0, 1, ":" + K.clean(win.typed).slice(-(b.w - 4)), C.val); b.put(e, 1, " ", C.ink, C.lab); return; }
            if (win.word) { b.put(0, 1, K.fit(win.word, b.w - 1), win.wordBad ? C.lab : C.val, "", win.wordBad); return; }
            let h = 0; for (const [k, d, m] of [["super d", "run", "run"], ["super 1-6", "desktop", ""], ["super h l", "window", ""], ["super n", "note", "note"], ["super s", "side panel", "side"], ["super w", "wallpaper", "walls"], ["super .", "theme", "theme"], ["super i", "settings", "settings"], ["super `", "power", "power"]]) { const h0 = h; if (h + k.length + d.length + 1 > b.w) break; h = b.put(h, 1, k + " ", C.lab); h = b.put(h, 1, d, C.dim); if (m) b.click(h0, 1, h - h0, 1, () => win.open(m)); h += 3; }
        }
    }
}
