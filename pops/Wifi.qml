import QtQuick
import Quickshell.Networking
import "../core"
import "../core/Parse.js" as P
import "../engine/Cells.js" as K
Pop {
    id: p
    property var ask: null              // the network whose password is being typed
    property string typed: ""
    property string told: ""           // what the last connect did
    property var trying: null
    readonly property var card: { for (const d of Networking.devices.values) if (d.type === DeviceType.Wifi) return d; return null; }
    readonly property var nets: { if (!card) return []; const L = card.networks.values.filter(n => n.name); return L.slice().sort((a, b) => (b.connected - a.connected) || (b.known - a.known) || (b.signalStrength - a.signalStrength)).slice(0, 12); }
    watch: [Networking.wifiEnabled, nets.map(n => n.name + n.connected + n.known + n.stateChanging + Math.round(n.signalStrength * 20)).join(), typed, told, Math.round(Sys.down / 1e5)].join("|")
    function open() { ask = null; typed = ""; told = ""; if (card && !Do.test) card.scannerEnabled = true; }
    function closed() { typed = ""; ask = null; if (card && !Do.test) card.scannerEnabled = false; }
    function secured(n) { return n.security !== WifiSecurityType.Open && n.security !== WifiSecurityType.Owe; }
    function pick(n) {
        if (n.connected) { told = `Already connected to ${n.name}`; return; }
        if (secured(n) && !n.known) { if (!active) host.show("wifi"); const m = host.pops.wifi; m.ask = n; m.typed = ""; host.redraw(); return; }
        trying = n; told = `Connecting to ${n.name}...`; Do.act("wifi connect", () => n.connect());
    }
    function send() { const n = ask, w = typed; if (!n || w.length < 8) { told = "A Wi-Fi password has at least 8 characters"; return; } trying = n; told = `Connecting to ${n.name}...`; ask = null; typed = ""; Do.act("wifi connect with password", () => n.connectWithPsk(w)); }
    Connections {
        target: p.trying; ignoreUnknownSignals: true
        function onConnectionFailed(reason) { const n = p.trying, pw = reason === ConnectionFailReason.NoSecrets || reason === ConnectionFailReason.WifiAuthTimeout; p.told = pw ? `Wrong password for ${n.name}?` : `Could not connect to ${n.name}`; if (pw && p.active) { p.ask = n; p.typed = ""; } p.trying = null; }
        function onConnectedChanged() { if (p.trying && p.trying.connected) { p.told = `Connected to ${p.trying.name}`; p.trying = null; } }
    }
    function rows() {
        const L = [{ n: "wi-fi", v: Networking.wifiEnabled, do: () => Do.act("wifi " + (Networking.wifiEnabled ? "off" : "on"), () => Networking.wifiEnabled = !Networking.wifiEnabled) }];
        if (!card) return [{ n: "No Wi-Fi card found", dim: true }]; if (!Networking.wifiEnabled) return L;
        if (!nets.length) L.push({ n: "Looking for networks", dim: true });
        for (const n of nets) L.push({ n: Do.test ? "network " + (nets.indexOf(n) + 1) : n.name, v: `${n.connected ? "connected" : n.stateChanging ? "connecting" : n.known ? "saved" : secured(n) ? "locked" : "open"} ${K.padL(Math.round(n.signalStrength * 100), 4)}%`, do: () => pick(n) });
        L.push({ n: "internet", v: !Web.linked ? "not connected" : Web.dead ? "signal, but no internet" : Web.known ? "works" : "checking", dim: true }, { n: "used today on this laptop", v: P.size(Web.usedToday) + (Conf.limit ? ` of ${Conf.limit} GB` : ""), dim: true });
        L.push({ n: "down now", v: P.rate(Sys.down) + "/s", dim: true }); return L;
    }
    function draw(b) {
        const L = rows(); if (told) L.push({ n: told, dim: true }); menu(b, "wifi", "wi-fi", L, ask ? [["enter", "connect"], ["esc", "back"]] : [["enter", "choose"], ["f", "forget"], ["tab", "next menu"]], 54);
        if (ask) { const w = 54, x = b.panes[0].x, y = b.panes[0].y - 5; b.pop(x, y, w, 5, "password"); b.put(x + 3, y + 1, K.fit(ask.name, w - 6), c.val); const e = b.put(x + 3, y + 3, "■".repeat(Math.min(44, typed.length)), c.lab); b.put(e, y + 3, " ", c.ink, c.lab); }
    }
    function key(k) {
        if (ask) { if (k === "Escape") { ask = null; typed = ""; } else if (k === "Enter") send(); else if (k === "Backspace") typed = typed.slice(0, -1); else if (k.length === 1 && typed.length < 63) typed += k; return true; }
        const n = nets[sel - 1]; if (k === "f") { if (n && n.known && Networking.wifiEnabled) twice(n.name, () => { told = `Forgot ${n.name}`; Do.act("wifi forget", () => n.forget()); }); if (asked) told = `f again to forget ${n.name}`; return true; }
        return menuKey(k, rows());
    }
}
