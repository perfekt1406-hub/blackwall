import QtQuick
import Quickshell.Bluetooth
import "../core"
Pop {
    id: p
    property string told: ""
    readonly property var ad: Bluetooth.defaultAdapter
    readonly property var devs: ad ? ad.devices.values.filter(d => d.paired || d.connected || (ad.discovering && d.deviceName)).slice().sort((a, b) => (b.connected - a.connected) || (b.paired - a.paired) || a.name.localeCompare(b.name)).slice(0, 12) : []
    watch: [ad ? ad.enabled : "", ad ? ad.discovering : "", devs.map(d => d.address + d.name + d.state + d.paired + d.pairing + d.battery).join(), told].join("|")
    function closed() { told = ""; if (ad && ad.discovering && !Do.test) ad.discovering = false; }
    function word(d) { return d.pairing ? "pairing" : d.state === BluetoothDeviceState.Connecting ? "connecting" : d.connected ? "connected" + (d.batteryAvailable ? "  " + Math.round(d.battery * 100) + "%" : "") : d.paired ? "paired" : "new"; }
    function pick(d) { if (d.connected) Do.act("bt disconnect", () => d.disconnect()); else if (d.paired) Do.act("bt connect", () => d.connect()); else Do.act("bt pair", () => { d.trusted = true; d.pair(); }); }
    function rows() {
        if (!ad) return [{ n: "No Bluetooth found", dim: true }]; const L = [{ n: "bluetooth", v: ad.enabled, do: () => Do.act("bt " + (ad.enabled ? "off" : "on"), () => ad.enabled = !ad.enabled) }]; if (!ad.enabled) return L;
        for (const d of devs) L.push({ n: d.name, v: word(d), do: () => pick(d) });
        L.push({ n: ad.discovering ? "looking for devices" : "look for devices", v: ad.discovering ? "enter stops" : "", do: () => Do.act("bt scan", () => ad.discovering = !ad.discovering) }); return L;
    }
    function draw(b) { menu(b, "bluetooth", "bluetooth", rows(), [["enter", "connect or not"], ["tab", "next menu"]], 54); }
    function key(k) { return menuKey(k, rows()); }
}
