import QtQuick
import "../core"
import "../core/Edit.js" as E
import "../engine/Cells.js" as K
Pop {
    id: p
    property string path: ""            // "" is a new note that has no file yet
    property var doc: new E.Doc("# ")
    property bool dirty: false
    property int from: 0
    property string find: ""
    property bool listing: false
    Connections { target: Notes; function onChanged() { if (p.active) p.host.redraw(); } function onOutside(path) { if (path === p.path && !p.dirty) p.load(path); } }
    Timer { id: late; interval: p.path ? 600 : 3000; onTriggered: p.store() }
    function load(f) { store(); path = f; doc = new E.Doc(Notes.text(f)); from = 0; dirty = false; if (active) host.redraw(); }
    function fresh() { store(); path = ""; doc = new E.Doc("# "); from = 0; dirty = false; listing = false; }
    function store() { late.stop(); if (!dirty) return; dirty = false; const t = doc.text(); if (path) Notes.save(path, t); else if (t.replace(/^#+\s*$/, "").trim()) path = Notes.create(t); }
    function open() { Notes.busy = true; Notes.scan(); listing = false; find = ""; if (path && !Notes.files.some(f => f.path === path)) { path = ""; dirty = false; } if (!path && !dirty) { if (Notes.files.length) load(Notes.files[0].path); else fresh(); } else if (path && !dirty) load(path); }
    function closed() { store(); Notes.busy = false; }
    function seen() { const q = find.toLowerCase(); return Notes.files.filter(f => !q || Notes.text(f.path).toLowerCase().includes(q)); }
    // the text itself, w cells wide and vh rows high; also used by the window on desktop 5
    function body(b, X, Y, mw, vh, focus, plain) {
        const R = doc.wrap(mw), cr = doc.rowOf(R); if (cr < from) from = cr; if (cr >= from + vh) from = cr - vh + 1; from = Math.max(0, Math.min(from, R.length - 1));
        for (let i = 0; i < vh; i++) { const r = R[from + i]; if (!r) { if (!plain) b.put(X, Y + i, "~", c.line); continue; } const line = doc.t[r[0]], hd = line[0] === "#", done = /^\s*- \[x\]/i.test(line); b.put(X, Y + i, r[2], hd ? c.lab : done ? c.dim : c.val, "", hd); if (focus && from + i === cr) { const cx = K.clean(r[2].slice(0, doc.x - r[1])).length, ch = K.clean(r[2].slice(doc.x - r[1]))[0] || " "; b.put(X + cx, Y + i, ch, c.ink, c.lab); } }
        const f0 = from; b.click(X, Y, mw + 1, vh, (btn, cx) => {}, null); for (let i = 0; i < vh; i++) b.click(X, Y + i, mw + 1, 1, (btn, cx) => { const r = R[Math.min(R.length - 1, f0 + i)]; doc.y = r[0]; doc.x = f0 + i < R.length ? Math.min(doc.t[r[0]].length, r[1] + Math.min(cx, r[2].length)) : doc.t[r[0]].length; }, n => { for (let k = 0; k < Math.abs(n) * 3; k++) doc.key(n > 0 ? "Up" : "Down"); });
    }
    function draw(b) {
        const w = Math.min(66, b.w - 4), h = Math.min(20, b.h - 4), x = Math.floor((b.w - w) / 2), y = Math.floor((b.h - h) / 2) - 1, vh = h - 5;
        if (listing) {
            const L = seen(); b.pop(x, y, w, h, "notes", `${L.length} of ${Notes.files.length}`); b.put(x + 3, y + 1, "/", c.lab, "", 1); const e = b.put(x + 5, y + 1, K.clean(find).slice(-(w - 10)), c.val); b.put(e, y + 1, " ", c.ink, c.lab); sel = Math.max(0, Math.min(sel, L.length - 1)); const top = Math.max(0, sel - vh + 2); if (!L.length) b.put(x + 3, y + 3, find ? "No match" : "No notes yet", c.dim);
            L.slice(top, top + vh - 1).forEach((f, k) => { const i = top + k, on = i === sel, yy = y + 3 + k, bg = on ? c.lab : "", d = Qt.formatDate(new Date(f.at), "d MMM"); if (on) b.fill(x + 1, yy, w - 2, 1, bg); b.put(x + 3, yy, K.fit(E.name(Notes.text(f.path)), w - 14), on ? c.ink : c.val, bg, on); b.put(x + w - 3 - d.length, yy, d, on ? c.ink : c.dim, bg); b.click(x + 1, yy, w - 2, 1, () => { listing = false; load(f.path); }); });
            b.hints(x + 3, y + h - 2, [["enter", "open"], ["del", "delete"], ["esc", "back"]]); return;
        }
        b.pop(x, y, w, h, path ? E.name(doc.text()) : "new note", dirty ? "" : path ? "saved" : ""); body(b, x + 3, y + 2, w - 7, vh, true);
        b.hints(x + 3, y + h - 2, [["esc", "close"], ["^n", "new"], ["^f", "find"], ["^d", "delete"], ["^z", "undelete"]]);
    }
    function ctrl(k) {
        if (k === "n") fresh(); else if (k === "f") { store(); listing = true; find = ""; sel = 0; } else if (k === "d") kill(path); else if (k === "z") { const n = Notes.undo(); Do.say(n ? `"${n}" is back` : "Nothing to bring back"); } else if (k === "v") paste.running = true; else return false; return true;
    }
    function kill(f) { if (!f) { fresh(); return; } const L = seen(), i = L.findIndex(q => q.path === f), n = L[i + 1] || L[i - 1]; if (f === path) { dirty = false; late.stop(); path = ""; } Notes.remove(f); if (f !== path && !path) { if (n) load(n.path); else fresh(); } }
    function insert(t) { doc.insert(t); dirty = true; late.restart(); host.redraw(); }
    Paste { id: paste; onGot: t => { if (p.active && !p.listing) p.insert(t); } }
    function key(k) {
        if (listing) { const L = seen(); if (k === "Escape") listing = false; else if (k === "Down") sel = (sel + 1) % Math.max(1, L.length); else if (k === "Up") sel = (sel + L.length - 1) % Math.max(1, L.length); else if (k === "Enter") { if (L[sel]) { listing = false; load(L[sel].path); } } else if (k === "Delete") { if (L[sel]) kill(L[sel].path); } else if (k === "Backspace") { find = find.slice(0, -1); sel = 0; } else if (k.length === 1) { find += k; sel = 0; } return true; }
        if (k === "Escape") return false; const r = doc.key(k); if (r === true) { dirty = true; late.restart(); } return r !== null;
    }
}
