import QtQuick
import Quickshell
import Quickshell.Io
import "../core"
import "../core/Parse.js" as P
import "../engine/Cells.js" as K
Pop {
    id: p
    property int page: 0
    property bool typing: false
    property string typed: ""
    property var disks: []
    property var facts: []
    property int packs: -1
    readonly property var pages: ["look", "sound", "screen", "input", "network", "bluetooth", "keys", "storage", "updates", "system"]
    watch: [Conf.night, Conf.warmth, Conf.apps, Conf.desks, Conf.ears, JSON.stringify(Conf.input), JSON.stringify(Live.own), Conf.fx, Conf.theme, Conf.dark, Conf.city, Conf.limit, Conf.wall, Sys.bright, Snd.vol, Snd.mute, Snd.mic, Web.dead, Math.round(Web.usedToday / 1e6), disks.length, facts.length, packs, wifi.watch, blue.watch, sound.watch].join("|")
    Wifi { id: wifi; host: p.host } Blue { id: blue; host: p.host } Sound { id: sound; host: p.host }
    function open() { typing = false; df.running = true; info.running = true; up.running = true; }
    function closed() { typing = false; typed = ""; }
    Process { id: df; command: ["sh", "-c", "df -B1 --output=target,size,used -x tmpfs -x devtmpfs -x efivarfs -x overlay -x squashfs | tail -n +2"]; stdout: StdioCollector { onStreamFinished: { const L = [], seen = {}; for (const l of text.split("\n")) { const m = /^(.+?)\s+(\d+)\s+(\d+)$/.exec(l.trim()); if (m && +m[2] > 1e9 && !seen[m[2] + m[3]]) { seen[m[2] + m[3]] = 1; L.push({ n: m[1], size: +m[2], used: +m[3] }); } } p.disks = L.slice(0, 10); } } }
    Process { id: info; command: ["sh", "-c", "cat /etc/hostname; . /etc/os-release; echo \"$PRETTY_NAME\"; uname -r; nproc; cut -d. -f1 /proc/uptime"]; stdout: StdioCollector { onStreamFinished: p.facts = text.trim().split("\n") } }
    Process { id: up; command: ["sh", "-c", "pacman -Qu 2>/dev/null | grep -vc '\\[ignored\\]'"]; stdout: StdioCollector { onStreamFinished: p.packs = parseInt(text) || 0 } }
    readonly property var themes: ["mono", "red", "blue", "purple"]
    function rows() {
        const n = pages[page], info2 = (a, v) => ({ n: a, v: v });
        if (n === "look") return [{ n: "theme", pick: Conf.theme, turn: d => Conf.theme = themes[(Math.max(0, themes.indexOf(Conf.theme)) + d + 4) % 4] }, { n: "glass darkness", v: Math.round(Conf.dark * 100), set: v => Conf.dark = Math.max(0.4, v / 100) }, { n: "glow and scanlines", v: Conf.fx, do: () => Conf.fx = !Conf.fx }, { n: "apps see-through", v: (100 - Conf.apps) * 2.5, text: `${100 - Conf.apps}%`, set: v => Conf.apps = 100 - Math.round(v / 5) * 2 }, { n: "windows on desktops 4 and 5", v: Conf.desks, do: () => Conf.desks = !Conf.desks }, { n: "wallpaper", v: Conf.wall ? Conf.wall.split("/").pop() : "choose", do: () => host.show("walls") }, { n: "city for the weather", v: Conf.city || "found by itself", do: () => { typing = true; typed = Conf.city; } }];
        if (n === "sound") return sound.rows().concat([{ n: "headphones go in at most at", v: Conf.ears, text: Conf.ears >= 100 ? "off" : Conf.ears + "%", set: v => Conf.ears = Math.max(10, v) }]); if (n === "bluetooth") return blue.rows();
        if (n === "screen") { const N = ["off", "on", "at night"]; return (Sys.bright >= 0 ? [{ n: "brightness", v: Sys.bright, set: v => Sys.setBright(v) }] : [{ n: "This screen's brightness cannot be set", dim: true }]).concat([{ n: "night light", pick: Conf.night, turn: d => Conf.night = N[(N.indexOf(Conf.night) + d + 3) % 3] }, { n: "warmth", v: (6500 - Conf.warmth) / 40, text: Conf.warmth + " K", set: v => Conf.warmth = 6500 - Math.round(v / 5) * 200 }]); }
        if (n === "input") { const Y = ["us", "gb", "de", "fr", "es", "it"], y = Y.includes(Live.layout) ? Y : [Live.layout].concat(Y); return [{ n: "pointer speed", v: (Live.speed + 1) * 50, set: v => Live.put("speed", v / 50 - 1) }, { n: "natural scrolling", v: Live.natural, do: () => Live.put("natural", !Live.natural) }, { n: "tap to click", v: Live.tap, do: () => Live.put("tap", !Live.tap) }, { n: "keyboard layout", pick: Live.layout, turn: d => Live.put("layout", y[(y.indexOf(Live.layout) + d + y.length) % y.length]) }, { n: "key repeat", v: (Live.repeat - 10) / .7, text: Live.repeat + " /s", set: v => Live.put("repeat", Math.round(10 + v * .7)) }, { n: "back to my own", v: Object.keys(Conf.input).length ? "" : "in use", do: () => Conf.input = ({}) }]; }
        if (n === "network") return [{ n: "internet", v: !Web.linked ? "not connected" : Web.dead ? "signal, but no internet" : Web.known ? "works" : "checking" }, { n: "used today on this laptop", v: P.size(Web.usedToday) + (Conf.limit ? ` of ${Conf.limit} GB` : "") }, { n: "daily limit", pick: Conf.limit ? Conf.limit + " GB" : "none", turn: d => Conf.limit = Math.max(0, Conf.limit + d) }].concat(wifi.rows());
        if (n === "keys") return [["run", "super d"], ["terminal", "super t"], ["files", "super e"], ["browser", "super b"], ["close window", "super q"], ["note", "super n"], ["calendar", "super c"], ["clipboard", "super v"], ["settings", "super i"], ["wallpapers", "super w"], ["lock", "super tab"], ["power", "super `"], ["screenshot", "delete"], ["screenshot, choose", "shift delete"], ["color", "super shift c"], ["record", "super r"]].map(x => info2(x[0], x[1]));
        if (n === "storage") return disks.length ? disks.map(d => ({ n: d.n, bar: d.used / d.size * 100, v: `${P.size(d.used)} of ${P.size(d.size)}` })) : [{ n: "Looking", dim: true }];
        if (n === "updates") return [info2("packages ready", packs < 0 ? "looking" : packs === 0 ? "none known" : String(packs)), { n: "Ask the agent on Discord to update: it makes a snapshot first", dim: true }];
        const f = facts; return f.length < 5 ? [{ n: "Looking", dim: true }] : [info2("name", f[0]), info2("system", f[1]), info2("kernel", f[2]), info2("processor", f[3] + " threads"), info2("on for", P.span(+f[4]))];
    }
    function draw(b) {
        const L = rows(), w = Math.min(118, b.w - 4), h = Math.min(b.h - 4, 26), x = Math.floor((b.w - w) / 2), y = Math.floor((b.h - h) / 2), X = x + 25, iw = w - 28, gap = L.length <= Math.floor((h - 5) / 2) ? 2 : 1, room = Math.floor((h - 5) / gap); sel = Math.max(0, Math.min(sel, L.length - 1)); const top = Math.max(0, sel - room + 1); b.pop(x, y, w, h, "settings", pages[page]);
        pages.forEach((n, i) => { const on = i === page, yy = y + 2 + i * 2; if (on) b.fill(x + 2, yy, 18, 1, c.lab); b.put(x + 4, yy, n, on ? c.ink : c.val, on ? c.lab : "", on); b.click(x + 2, yy, 18, 2, () => { page = i; sel = 0; typing = false; }); }); for (let j = 2; j < h - 2; j++) b.put(x + 22, y + j, "│", "w.14");
        L.slice(top, top + room).forEach((r, k) => {
            const i = top + k, yy = y + 2 + k * gap, on = i === sel, bg = on ? "w.09" : "", v = r.v; if (on) b.fill(X - 1, yy, iw + 2, 1, bg); b.put(X + 1, yy, K.fit(r.n, r.dim ? iw - 2 : 26), r.dim ? c.dim : on ? c.lab : c.val, bg, on); b.click(X, yy, iw, 1, () => { sel = i; if (r.do) r.do(); else if (r.turn) r.turn(1); });
            const vx = X + 28; if (r.set) { b.bars(vx, yy, 30, v); b.put(vx + 32, yy, r.text || K.padL(Math.round(v), 3) + "%", c.val, bg); b.click(vx, yy, 30, 1, (btn, cx) => { sel = i; r.set(Math.round((cx + 1) / 30 * 20) * 5); }, n => r.set(Math.max(0, Math.min(100, v + n * 5)))); }
            else if (r.bar !== undefined) { b.meter(vx, yy, 18, r.bar); b.put(vx + 20, yy, v, c.val, bg); } else if (r.pick !== undefined) { b.put(vx, yy, `< ${r.pick} >`, c.val, bg); } else if (typeof v === "boolean") b.put(vx, yy, v ? " on " : " off", v ? c.ink : c.dim, v ? c.lab : bg, v); else if (v !== undefined) b.put(vx, yy, K.fit(v, 40), c.dim, bg);
        });
        if (typing) { b.pop(x + 25, y + h - 7, 50, 4, "city, empty finds it by itself"); const e = b.put(x + 28, y + h - 5, K.clean(typed).slice(-42), c.val); b.put(e, y + h - 5, " ", c.ink, c.lab); }
        b.hints(X + 1, y + h - 2, typing ? [["enter", "keep"], ["esc", "back"]] : [["j k", "row"], ["h l", "change"], ["enter", "choose"], ["tab", "next page"]]);
    }
    function key(k) {
        if (typing) { if (k === "Escape") typing = false; else if (k === "Enter") { Conf.city = typed.trim(); typing = false; } else if (k === "Backspace") typed = typed.slice(0, -1); else if (k.length === 1 && typed.length < 60) typed += k; return true; }
        const ask = pages[page] === "network" && wifi.ask; if (ask) return wifi.key(k); const L = rows(), r = L[sel]; if (move(k, L.length)) return true; if (k === "Tab" || k === "Backtab") { page = (page + (k === "Tab" ? 1 : pages.length - 1)) % pages.length; sel = 0; return true; }
        const d = k === "l" || k === "Right" ? 1 : k === "h" || k === "Left" ? -1 : 0; if (d && r && r.turn) r.turn(d); else if (d && r && r.set) r.set(Math.max(0, Math.min(100, Math.round(r.v / 5) * 5 + d * 5))); else if ((k === "Enter" || k === " ") && r) { if (r.do) r.do(); else if (r.turn) r.turn(1); } else return !!d; return true;
    }
}
