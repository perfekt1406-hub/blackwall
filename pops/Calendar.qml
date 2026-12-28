import QtQuick
import "../core"
import "../engine/Cells.js" as K
Pop {
    id: p
    property var day: new Date()
    property string typed: ""
    property bool typing: false
    property int row: -1                // -1: the days, otherwise a to-do below
    watch: JSON.stringify(Plans.days)
    function open() { day = new Date(); typing = false; typed = ""; row = -1; }
    function shift(n) { const d = new Date(day.getFullYear(), day.getMonth(), day.getDate() + n, 12); day = d; row = -1; }
    function month(n) { const last = new Date(day.getFullYear(), day.getMonth() + n + 1, 0).getDate(); day = new Date(day.getFullYear(), day.getMonth() + n, Math.min(day.getDate(), last), 12); row = -1; }
    function draw(b) {
        const y0 = day.getFullYear(), m0 = day.getMonth(), first = (new Date(y0, m0, 1).getDay() + 6) % 7, n = new Date(y0, m0 + 1, 0).getDate(), all = Plans.of(day), room = Math.max(1, b.h - 20), top = Math.max(0, row - room + 1), L = all.slice(top, top + room), w = 50, h = 14 + Math.max(1, L.length + (typing ? 1 : 0)), x = b.w - w - 1, y = 1, today = Plans.key(new Date());
        if (row >= all.length) row = all.length - 1;
        b.pop(x, y, w, h, Qt.formatDate(day, "MMMM yyyy")); "mo tu we th fr sa su".split(" ").forEach((s, i) => b.put(x + 6 + i * 5, y + 2, K.padL(s, 3), c.dim));
        for (let i = 1; i <= n; i++) { const q = first + i - 1, d = new Date(y0, m0, i, 12), now = Plans.key(d) === today, on = i === day.getDate(), cx = x + 6 + (q % 7) * 5, yy = y + 3 + Math.floor(q / 7), bg = on ? c.lab : now ? c.slab : ""; b.put(cx, yy, K.padL(i, 3), on ? c.ink : now ? c.lab : q % 7 > 4 ? c.dim : c.val, bg, on || now); b.put(cx + 3, yy, Plans.of(d).some(t => !t.done) ? "•" : " ", on ? c.ink : c.lab, bg); b.click(cx, yy, 5, 1, () => { day = d; typing = false; row = -1; }); }
        b.click(x + 1, y + 1, w - 2, 9, () => {}, k => month(k > 0 ? -1 : 1)); b.put(x + 4, y + 10, Qt.formatDate(day, "dddd d MMMM"), c.lab, "", 1); let yy = y + 11;
        if (!all.length && !typing) b.put(x + 4, yy, "Nothing planned", c.dim);
        L.forEach((t, k) => { const i = top + k, on = i === row, bg = on ? c.hover : ""; if (on) b.fill(x + 1, yy, w - 2, 1, bg); b.put(x + 4, yy, t.done ? "[x]" : "[ ]", t.done ? c.dim : c.lab, bg); b.put(x + 8, yy, K.h12(t.t), c.dim, bg); b.put(x + 17, yy, K.fit(t.s, w - 20), t.done ? c.dim : c.val, bg); b.click(x + 1, yy, w - 2, 1, () => { row = i; Plans.tick(day, i); }); yy++; });
        if (typing) { b.put(x + 4, yy, "[ ]", c.lab); const s = K.clean(typed), e = b.put(x + 8, yy, s.slice(-(w - 12)), c.val); b.put(e, yy, " ", c.ink, c.lab); if (!typed) b.put(x + 10, yy, "2pm what to do", c.dim); }
        b.hints(x + 4, y + h - 2, typing ? [["enter", "add"], ["esc", "stop"]] : row >= 0 ? [["enter", "done"], ["d", "remove"], ["a", "add"], ["esc", "days"]] : [["h j k l", "day"], ["a", "add"], ["t", "today"], ["tab", "list"]]);
    }
    function key(k) {
        if (typing) { if (k === "Escape") typing = false; else if (k === "Enter") { Plans.add(day, typed); typing = false; } else if (k === "Backspace") typed = typed.replace(/[\ud800-\udbff][\udc00-\udfff]$|[\s\S]$/, ""); else if (k.length === 1 || /^[\ud800-\udbff]/.test(k)) { if (typed.length < 200) typed += k; } return true; }
        const L = Plans.of(day); if (k === "a") { typing = true; typed = ""; return true; } if (k === "t") { open(); return true; } if (k === "[" || k === "]") { month(k === "[" ? -1 : 1); return true; }
        if (k === "Tab") { row = row < 0 && L.length ? 0 : -1; return true; }
        if (row >= 0) { if (k === "Escape") row = -1; else if (k === "j" || k === "Down") row = (row + 1) % L.length; else if (k === "k" || k === "Up") row = (row + L.length - 1) % L.length; else if (k === "Enter" || k === " ") Plans.tick(day, row); else if (k === "d") Plans.drop(day, row); else return false; return true; }
        const d = { h: -1, Left: -1, l: 1, Right: 1, j: 7, Down: 7, k: -7, Up: -7 }[k]; if (!d) return false; shift(d); return true;
    }
}
