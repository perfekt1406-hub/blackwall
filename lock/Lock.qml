// The lock screen. The compositor keeps everything hidden until `locked` is false, also when this shell dies.
import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Services.Pam
import "../engine"
import "../engine/Cells.js" as K
import "../core"

Scope {
    id: s
    property string typed: ""
    property string told: ""
    property int wrong: 0
    property bool checking: false
    readonly property alias locked: lock.locked
    readonly property bool secure: lock.secure
    signal redraw()
    function start() { if (lock.locked) return; typed = ""; told = ""; wrong = 0; checking = false; lock.locked = true; }
    function press(k) {
        if (checking) return; if (k === "Enter") { if (!typed) return; checking = true; told = "Checking"; if (!pam.start()) fail("Could not check the password"); } else if (k === "Escape") { typed = ""; told = ""; } else if (k === "Backspace") typed = typed.replace(/[\ud800-\udbff][\udc00-\udfff]$|[\s\S]$/, ""); else if (k.length >= 1 && typed.length < 512) { if (!/^[A-Z][a-z]+$/.test(k)) { typed += k; told = ""; } } redraw();
    }
    function fail(t) { typed = ""; checking = false; told = t; redraw(); }
    PamContext {
        id: pam
        config: "hyprlock"; configDirectory: Quickshell.env("TUI_PAM") || "/etc/pam.d"
        onPamMessage: { if (responseRequired) respond(s.typed); }
        onCompleted: r => { if (r === PamResult.Success) { s.typed = ""; s.told = ""; s.checking = false; lock.locked = false; } else if (r === PamResult.MaxTries) s.fail("Too many tries, wait a moment"); else { s.wrong++; s.fail(s.wrong > 1 ? `Wrong password, ${s.wrong} times now` : "Wrong password, try again"); } }
        onError: s.fail("Could not check the password")
    }
    SystemClock { id: clk; precision: SystemClock.Minutes; onDateChanged: s.redraw() }
    readonly property var digits: ({ 0: [7,5,5,5,7], 1: [2,6,2,2,7], 2: [7,1,7,4,7], 3: [7,1,7,1,7], 4: [5,5,7,1,1], 5: [7,4,7,1,7], 6: [7,4,7,5,7], 7: [7,1,1,1,1], 8: [7,5,7,5,7], 9: [7,5,7,1,7], ":": [0,1,0,1,0] })
    WlSessionLock {
        id: lock
        WlSessionLockSurface {
            id: surf
            color: "#000000"
            Image { anchors.fill: parent; source: Conf.wall ? "file://" + encodeURI(Conf.wall).replace(/#/g, "%23").replace(/\?/g, "%3F") : ""; fillMode: Image.PreserveAspectCrop; asynchronous: true; sourceSize.width: surf.width }
            Repeater { model: g.panes; Rectangle { required property var modelData; x: modelData.x * 8; y: modelData.y * 20; width: modelData.w * 8; height: modelData.h * 20; color: K.pane(Conf.theme); opacity: 0.82 } }
            Connections { target: s; function onRedraw() { g.redraw(); } }
            Connections { target: Noti; function onChanged() { g.redraw(); } }
            Grid {
                id: g; property var panes: []; property string pk: ""
                anchors.fill: parent; theme: Conf.theme; focus: true
                Component.onCompleted: forceActiveFocus()
                Keys.onPressed: e => { const N = { [Qt.Key_Escape]: "Escape", [Qt.Key_Return]: "Enter", [Qt.Key_Enter]: "Enter", [Qt.Key_Backspace]: "Backspace" }; if (e.key === Qt.Key_U && (e.modifiers & Qt.ControlModifier)) s.press("Escape"); else { const k = N[e.key] || ((e.modifiers & (Qt.ControlModifier | Qt.MetaModifier)) || !e.text || e.text.charCodeAt(0) < 32 ? "" : e.text); if (k) s.press(k); } e.accepted = true; }
                paint: b => {
                    const C = K.C, w = 50, x = Math.floor((b.w - w) / 2), y = Math.floor(b.h / 2) - 8; let cx = x + 7; b.panes.push({ x: x, y: y, w: w, h: 14 });
                    const [t, ap] = K.h12(Qt.formatTime(clk.date, "HH:mm")).split(" "); for (const ch of t) { const n = ch === ":" ? 1 : 3; s.digits[ch].forEach((v, j) => { for (let i = 0; i < n; i++) if (v >> (n - 1 - i) & 1) b.put(cx + i * 2, y + 2 + j, "██", C.lab); }); cx += n * 2 + 2; } b.put(cx, y + 6, ap, C.val);
                    b.put(x + 7, y + 8, Qt.formatDate(clk.date, "dddd d MMMM"), C.val); b.put(x + 7, y + 11, "password ", C.dim); const e = b.put(x + 16, y + 11, "■".repeat(Math.min(24, Array.from(s.typed).length)), s.checking ? C.dim : C.lab); if (!s.checking) b.put(e, y + 11, " ", C.ink, C.lab); b.put(x + 7, y + 12, K.fit(s.told, w - 9), C.lab, "", 1);
                    const f = [Sys.hasBat ? `bat ${Sys.batPct}%${Sys.plugged ? " +" : ""}` : "", Noti.list.length ? `${Noti.list.length} new notification${Noti.list.length > 1 ? "s" : ""}` : "nothing new"].filter(Boolean).join("     "), fx = Math.floor((b.w - f.length) / 2); b.panes.push({ x: fx - 3, y: y + 15, w: f.length + 6, h: 3 }); b.put(fx, y + 16, f, C.val);
                    const k = JSON.stringify(b.panes); if (k !== pk) { pk = k; panes = b.panes; }
                }
            }
        }
    }
}
