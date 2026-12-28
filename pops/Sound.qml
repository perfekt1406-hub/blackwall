import QtQuick
import "../core"
Pop {
    watch: [Snd.vol, Snd.mute, Snd.mic, Snd.sink ? Snd.sink.id : 0, Snd.sinks.length, Snd.apps.map(a => a.id + ":" + (a.audio ? a.audio.volume.toFixed(2) + a.audio.muted : "")).join()].join("|")
    function rows() {
        const L = [];
        if (Snd.ready) L.push({ n: "volume", v: Snd.mute ? 0 : Math.min(100, Snd.vol), set: v => Snd.setOn(Snd.sink, v), do: () => Snd.toggleMute() }, { n: "output", v: Snd.label(Snd.sink), do: Snd.sinks.length > 1 ? () => Snd.nextSink() : null });
        else L.push({ n: "No sound output found", dim: true });
        if (Snd.hasMic) L.push({ n: "microphone", v: Snd.mic, do: () => Snd.toggleMic() });
        for (const a of Snd.apps) L.push({ n: Snd.label(a), v: a.audio.muted ? 0 : Math.min(100, Math.round(a.audio.volume * 100)), set: v => Snd.setOn(a, v), do: () => a.audio.muted = !a.audio.muted });
        return L;
    }
    function draw(b) { menu(b, "sound", "sound", rows(), [["enter", "on or off"], ["h l", "change"], ["tab", "next menu"]], 56); }
    function key(k) { return menuKey(k, rows()); }
}
