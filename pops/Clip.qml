import QtQuick
import Quickshell
import Quickshell.Io
import "../core"
import "../engine/Cells.js" as K
Pop {
    id: p
    property string typed: ""
    property var list: []               // [{ id, text, image }], newest first, from cliphist
    property var pins: []
    FileView { path: Quickshell.stateDir + "/pins.json"; blockLoading: true; printErrors: false; onAdapterUpdated: writeAdapter(); JsonAdapter { id: store; property var pins: [] } }
    function open() { typed = ""; list = []; ls.running = true; pins = store.pins; }
    function closed() { typed = ""; list = []; }
    Process { id: ls; command: ["cliphist", "-preview-width", "300", "list"]; stdout: StdioCollector { onStreamFinished: { if (!p.active) return; const L = []; for (const l of text.split("\n").slice(0, 750)) { const i = l.indexOf("\t"); if (i < 1) continue; const t = l.slice(i + 1), m = /^\[\[ binary data (.*) \]\]$/.exec(t); L.push({ id: l.slice(0, i), text: m ? m[1] : t, image: !!m }); } p.list = L; p.host.redraw(); } } }
    // a pinned text is kept whole in our own file, so it outlives the history
    Process { id: whole; property string cut: ""; stdout: StdioCollector { onStreamFinished: { if (!text) return; store.pins = [{ text: text, id: whole.cut }].concat(store.pins.filter(q => q.text !== text)).slice(0, 30); p.pins = store.pins; p.host.redraw(); } } }
    function seen() { const q = typed.toLowerCase(); return pins.map(x => ({ pin: true, text: x.text, id: x.id })).concat(list.filter(l => !pins.some(x => x.id === l.id))).filter(l => !q || l.text.toLowerCase().includes(q)); }
    function use(e) { close(); if (!e) return; if (e.pin) Do.run(["wl-copy", "--", e.text]); else Do.run(["sh", "-c", "cliphist decode \"$1\" | wl-copy", "sh", e.id]); Do.say("Copied again"); }
    function draw(b) {
        const L = seen(), w = Math.min(80, b.w - 4), room = Math.min(18, b.h - 10), n = Math.max(1, Math.min(room, L.length)), h = n + 6, x = Math.floor((b.w - w) / 2), y = Math.max(1, Math.floor((b.h - h) / 2)); sel = Math.max(0, Math.min(sel, L.length - 1)); const top = Math.max(0, sel - room + 1);
        b.pop(x, y, w, h, "clipboard", `${L.length} of ${list.length + pins.filter(q => !list.some(l => l.id === q.id)).length}`); const e = b.put(x + 3, y + 1, K.clean(typed).slice(-(w - 8)), c.lab); b.put(e, y + 1, " ", c.ink, c.lab); if (!typed) b.put(x + 5, y + 1, "type to search", c.dim); if (!L.length) b.put(x + 3, y + 3, typed ? "No match" : "Nothing copied yet", c.dim);
        L.slice(top, top + n).forEach((q, k) => { const i = top + k, on = i === sel, yy = y + 3 + k, bg = on ? c.lab : ""; if (on) b.fill(x + 1, yy, w - 2, 1, bg); b.put(x + 3, yy, q.pin ? "pin" : q.image ? "img" : "", on ? c.ink : c.dim, bg, q.pin); b.put(x + 8, yy, K.fit(q.text.replace(/\s+/g, " ").trim(), w - 11), on ? c.ink : c.val, bg, on); b.click(x + 1, yy, w - 2, 1, () => use(q)); });
        const s = L[sel]; b.hints(x + 3, y + h - 2, [["enter", "copy"]].concat(s && !s.image ? [["tab", s.pin ? "unpin" : "pin"]] : [], [["del", "remove"], ["esc", "close"]]));
    }
    function key(k) {
        const L = seen(), s = L[sel]; if (k === "Escape") return false;
        if (k === "Down") sel = (sel + 1) % Math.max(1, L.length); else if (k === "Up") sel = (sel + L.length - 1) % Math.max(1, L.length); else if (k === "Enter") use(s);
        else if (k === "Tab") { if (s && s.pin) { store.pins = store.pins.filter(q => q.text !== s.text); pins = store.pins; } else if (s && !s.image && !whole.running) { whole.cut = s.id; whole.command = ["cliphist", "decode", s.id]; whole.running = true; } }
        else if (k === "Delete") { if (s) { if (s.pin) { store.pins = store.pins.filter(q => q.text !== s.text); pins = store.pins; } if (list.some(l => l.id === s.id)) { list = list.filter(l => l.id !== s.id); Do.run(["sh", "-c", "printf '%s\\t' \"$1\" | cliphist delete", "sh", s.id]); } } }
        else if (k === "Backspace") { typed = typed.slice(0, -1); sel = 0; } else if (k.length === 1) { typed += k; sel = 0; } return true;
    }
}
