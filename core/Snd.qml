pragma Singleton
import QtQuick
import Quickshell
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
    PwObjectTracker { objects: Pipewire.nodes.values.filter(n => n.audio) }
}
