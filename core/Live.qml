pragma Singleton
// What Hyprland itself has to do for the settings here. Written to live.lua, which bin/hypr.lua loads, so a reload keeps it.
import QtQuick
import Quickshell
import Quickshell.Io
import "Parse.js" as P

Singleton {
    id: s
    property var own: ({})              // the user's own values from hyprland.lua, for what is not set here
    readonly property string file: Quickshell.stateDir + "/live.lua"
    readonly property string glsl: Quickshell.stateDir + "/night.frag"
    property int minute: 0
    Timer { interval: 60000; running: Conf.night === "at night"; repeat: true; triggeredOnStart: true; onTriggered: { const d = new Date(); s.minute = d.getHours() * 60 + d.getMinutes(); } }
    function mins(t) { const m = /^(\d+):(\d+)$/.exec(t || ""); return m ? +m[1] * 60 + +m[2] : -1; }
    readonly property bool warm: Conf.night === "on" || (Conf.night === "at night" && (() => { const a = mins(Wx.w ? Wx.w.set : ""), b = mins(Wx.w ? Wx.w.rise : ""), from = a < 0 ? 1140 : a, to = b < 0 ? 420 : b; return minute >= from || minute < to; })())
    readonly property real speed: Conf.input.speed ?? own.speed ?? 0
    readonly property int repeat: Conf.input.repeat ?? own.repeat ?? 25
    readonly property bool natural: Conf.input.natural ?? own.natural ?? false
    readonly property bool tap: Conf.input.tap ?? own.tap ?? true
    readonly property string layout: Conf.input.layout ?? own.layout ?? "us"
    function put(k, v) { const o = Object.assign({}, Conf.input); o[k] = v; Conf.input = o; }
    readonly property string lua: {
        const i = Conf.input, a = [], t = []; if (i.speed !== undefined) a.push(`sensitivity = ${Number(i.speed).toFixed(2)}`); if (i.repeat !== undefined) a.push(`repeat_rate = ${Math.round(i.repeat)}`); if (/^[a-z]{2,8}$/.test(i.layout || "")) a.push(`kb_layout = "${i.layout}"`); if (i.natural !== undefined) t.push(`natural_scroll = ${!!i.natural}`); if (i.tap !== undefined) t.push(`tap_to_click = ${!!i.tap}`); if (t.length) a.push(`touchpad = { ${t.join(", ")} }`);
        const o = (Math.max(60, Math.min(100, Conf.apps)) / 100).toFixed(2), L = ["-- written by tui-desktop's settings"]; if (a.length) L.push(`hl.config({ input = { ${a.join(", ")} } })`);
        L.push(`hl.config({ decoration = { screen_shader = "${warm ? glsl : ""}" } })`);
        L.push(`tui_desks = ${Conf.desks}`, "if tui_clear then pcall(tui_clear) end");
        L.push(`hl.window_rule({ match = { class = "negative:^(kitty|host-terminal|org\\\\.quickshell|mpv|vlc|gimp.*|krita|imv|swayimg|polytrack.*|BambuStudio|steam_app.*)$" }, opacity = "${o} override ${o} override 1.0 override" })`); return L.join("\n") + "\n";
    }
    onLuaChanged: soon.restart()
    readonly property bool plain: Object.keys(Conf.input).length === 0
    onPlainChanged: if (plain) fresh.restart()
    Timer { id: fresh; interval: 900; onTriggered: Do.run(["hyprctl", "reload", "config-only"]) }
    readonly property string shader: { const [r, g, b] = P.kelvin(Conf.warmth); return `#version 300 es\nprecision highp float;\nin vec2 v_texcoord;\nuniform sampler2D tex;\nlayout(location = 0) out vec4 fragColor;\nvoid main() { vec4 c = texture(tex, v_texcoord); fragColor = vec4(c.rgb * vec3(${r.toFixed(3)}, ${g.toFixed(3)}, ${b.toFixed(3)}), c.a); }\n`; }
    onShaderChanged: soon.restart()
    Timer { id: soon; interval: 250; running: true; onTriggered: if (!Do.test) { write.command = ["sh", "-c", "printf %s \"$1\" > \"$2\"; printf %s \"$3\" > \"$4\"; hyprctl eval 'hl.config({ decoration = { screen_shader = \"\" } })' >/dev/null; hyprctl eval \"dofile(\\\"$4\\\")\"", "sh", s.shader, s.glsl, s.lua, s.file]; write.running = true; } }
    Process { id: write; stdout: StdioCollector { onStreamFinished: if (text.trim() !== "ok") console.warn("live.lua:", text.trim()) } }
    Process {
        running: !Do.test; command: ["sh", "-c", "for o in sensitivity repeat_rate kb_layout touchpad:natural_scroll touchpad:tap-to-click touchpad:tap_to_click; do echo \"$o $(hyprctl getoption input:$o 2>/dev/null | sed -n '1s/^[a-z]*: //p')\"; done"]
        stdout: StdioCollector { onStreamFinished: { const o = {}; for (const l of text.split("\n")) { const i = l.indexOf(" "), k = l.slice(0, i), v = l.slice(i + 1).trim(); if (i < 1 || !v || /no such/i.test(v)) continue; if (k === "sensitivity") o.speed = parseFloat(v) || 0; else if (k === "repeat_rate") o.repeat = parseInt(v) || 25; else if (k === "kb_layout") o.layout = v; else if (/natural/.test(k)) o.natural = /^(true|1)$/.test(v); else if (/tap/.test(k)) o.tap = /^(true|1)$/.test(v); } s.own = o; } }
    }
}
