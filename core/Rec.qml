pragma Singleton
// Screen recording with gpu-screen-recorder, as before.
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: s
    property bool on: false
    property real since: 0
    property string file: ""
    property string last: ""
    property bool sound: true
    property bool mic: false
    property bool pointer: true
    // what: a monitor's name, or "WxH+X+Y"
    function start(what) {
        if (on) return; const dir = (Quickshell.env("HOME") || "") + "/Videos/Recordings", snd = [sound ? "default_output" : "", mic ? "default_input" : ""].filter(Boolean).join("|"); file = `${dir}/${Qt.formatDateTime(new Date(), "yyyy-MM-dd_HH-mm-ss")}.mp4`;
        const cmd = ["gpu-screen-recorder", ...(/^\d+x\d+\+/.test(what) ? ["-w", "region", "-region", what] : ["-w", what]), "-f", "60", ...(snd ? ["-a", snd] : []), "-cursor", pointer ? "yes" : "no", "-o", file]; Do.note("run " + cmd.join(" ").replace(/\/\S*\//, ""));
        since = Date.now(); on = true; if (Do.test) return; gsr.command = ["sh", "-c", "mkdir -p \"$1\"; shift; exec \"$@\"", "sh", dir, ...cmd]; gsr.running = true;
    }
    function stop() { if (!on) return; Do.note("stop recording"); if (Do.test) { on = false; Noti.tell("recorder", "Recording saved", file.split("/").pop()); return; } gsr.signal(2); }
    Process { id: gsr; stderr: StdioCollector { id: err } onExited: code => { const secs = (Date.now() - s.since) / 1000; s.on = false; s.last = s.file; if (code && secs < 5) Noti.tell("recorder", "Recording did not start", err.text.trim().split("\n").pop(), true); else Noti.tell("recorder", "Recording saved", `Videos/Recordings/${s.file.split("/").pop()}`); } }
}
