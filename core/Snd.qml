pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Pipewire

Singleton {
    readonly property var sink: Pipewire.defaultAudioSink
    readonly property var source: Pipewire.defaultAudioSource
    readonly property var sinks: Pipewire.nodes.values.filter(n => n.isSink && !n.isStream && n.audio)
    readonly property var apps: Pipewire.nodes.values.filter(n => n.isStream && n.isSink && n.audio)
    readonly property bool ready: !!sink && sink.ready && !!sink.audio
    readonly property int vol: ready ? Math.round(sink.audio.volume * 100) : -1
    readonly property bool mute: ready && sink.audio.muted
    readonly property bool mic: !!source && !!source.audio && !source.audio.muted
    readonly property bool hasMic: !!source && !!source.audio
    function label(n) { const p = n.properties || {}; return p["application.name"] || n.nickname || n.description || n.name || "?"; }
    function setOn(n, v) { if (n && n.audio) { n.audio.muted = false; n.audio.volume = Math.max(0, Math.min(1, v / 100)); } }
    function step(d) { if (ready) setOn(sink, Math.round(vol / 5 + d) * 5); }
    function toggleMute() { if (ready) sink.audio.muted = !sink.audio.muted; }
    function toggleMic() { if (hasMic) source.audio.muted = !source.audio.muted; }
    function nextSink() { const L = sinks; if (L.length > 1) Pipewire.preferredDefaultAudioSink = L[(L.indexOf(sink) + 1) % L.length]; }
    // headphones just went in: not louder than Conf.ears (100: leave it alone). Turning up afterwards is up to the user.
    property bool ears: false
    onEarsChanged: if (ears) cap.restart()
    onSinkChanged: ask.restart()
    Timer { id: cap; interval: 400; onTriggered: if (ears && ready && Conf.ears < 100 && vol > Conf.ears) { setOn(sink, Conf.ears); Do.say(`Headphones: volume down to ${Conf.ears}%`); } }
    Timer { id: ask; interval: 300; running: true; onTriggered: port.running = true }
    Process { id: port; command: ["sh", "-c", "s=$(pactl get-default-sink) && pactl -f json list sinks | jq -r --arg s \"$s\" x27.[]|select(.name==$s)|[.name,(.active_port//\"\"),(.properties.\"device.form_factor\"//\"\")]|join(\" \")x27"]; stdout: StdioCollector { onStreamFinished: ears = /headphone|headset|earbud|bluez_output/i.test(text) } }
    Process { running: true; command: ["sh", "-c", "exec pactl subscribe | grep --line-buffered -E \"on (card|server)\""]; stdout: SplitParser { onRead: l => ask.restart() } }
    PwObjectTracker { objects: Pipewire.nodes.values.filter(n => n.audio) }
}
