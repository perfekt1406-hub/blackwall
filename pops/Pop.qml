// One kind of pop-up. The host calls open(), draw(buffer) and key(name); `watch` changing while it is open draws it again.
import QtQuick
import "../engine/Cells.js" as K

Item {
    id: p
    property var host: null
    property int sel: 0
    property string asked: ""           // what a second press would stop
    property string watch: ""
    readonly property bool active: !!host && host.pop === p
    readonly property var c: K.C
    onWatchChanged: if (active) host.redraw()
    function open() {}
    function closed() {}
    function draw(b) {}
    function key(k) { return false; }
    function close() { host.close(); }
    function twice(id, fn) { if (asked === id) { asked = ""; fn(); } else asked = id; }
    function move(k, n) { if (n < 1) return false; if (k === "j" || k === "Down") sel = (sel + 1) % n; else if (k === "k" || k === "Up") sel = (sel + n - 1) % n; else return false; asked = ""; return true; }
    // ---- a plain menu over the bottom line. Row: { n: name, v: text, true/false or number, do: Enter, set: slider, dim }
    function menu(b, what, title, rows, hints, width) {
        const w = Math.min(b.w - 2, width || 50), h = rows.length + 4, x = Math.max(1, Math.min(b.w - w - 1, (host.at[what] ?? b.w) - 2)), y = Math.max(1, b.h - 1 - h - 1); sel = Math.max(0, Math.min(sel, rows.length - 1)); b.pop(x, y, w, h, title);
        rows.forEach((r, i) => {
            const yy = y + 1 + i, on = i === sel, bg = on ? c.hover : ""; if (on) b.fill(x + 1, yy, w - 2, 1, bg);
            const v = r.v, vl = v === undefined ? 0 : r.set ? 29 : typeof v === "boolean" ? 5 : K.clean(v).length;
            b.put(x + 3, yy, K.fit(r.n, w - 8 - Math.min(vl, w - 20)), r.dim ? c.dim : on ? c.lab : c.val, bg, on); b.click(x + 1, yy, w - 2, 1, () => { sel = i; asked = ""; if (r.do) r.do(); });
            if (r.set) { b.bars(x + w - 32, yy, 22, v); b.put(x + w - 8, yy, K.padL(Math.round(v), 3) + "%", c.val, bg); b.click(x + w - 32, yy, 22, 1, (btn, cx) => { sel = i; r.set(Math.round((cx + 1) / 22 * 20) * 5); }, n => r.set(Math.max(0, Math.min(100, v + n * 5)))); }
            else if (typeof v === "boolean") b.put(x + w - 7, yy, v ? " on " : " off", v ? c.ink : c.dim, v ? c.lab : bg, v);
            else if (v !== undefined) { const s = K.fit(v, w - 20); b.put(x + w - 3 - s.length, yy, s, c.dim, bg); }
        });
        b.hints(x + 3, y + h - 2, hints || [["enter", "choose"], ["h l", "change"], ["tab", "next menu"]]);
    }
    function menuKey(k, rows) {
        if (move(k, rows.length)) return true; const r = rows[sel], d = k === "l" || k === "Right" ? 5 : k === "h" || k === "Left" ? -5 : 0;
        if (d && r && r.set) r.set(Math.max(0, Math.min(100, Math.round(r.v / 5) * 5 + d))); else if ((k === "Enter" || k === " " || d) && r && r.do) r.do(); else if (k === "Tab" || k === "Backtab") host.nextMenu(k === "Tab" ? 1 : -1); else return false;
        return true;
    }
}
