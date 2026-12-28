import QtQuick
import "../core"
import "../engine/Cells.js" as K
Pop {
    id: p
    property int from: 0
    Connections { target: Noti; function onChanged() { if (p.active) p.host.redraw(); } }
    function open() { from = 0; Noti.toasts = Noti.toasts.filter(t => t.urgent); }
    function groups() { const g = []; for (const n of Noti.list) { const o = g.find(q => q[0].app === n.app); if (o) o.push(n); else g.push([n]); } return g; }
    function draw(b) {
        const g = groups(), L = [].concat(...g), w = Math.min(72, b.w - 2), rows = []; g.forEach((q, i) => { if (i) rows.push(null); rows.push(q); for (const n of q) rows.push(n); }); sel = Math.max(0, Math.min(sel, L.length - 1));
        const vis = Math.max(1, Math.min(rows.length, b.h - 9)), at = rows.indexOf(L[sel]); if (at < from + 1) from = Math.max(0, at - 1); if (at >= from + vis) from = at - vis + 1; from = Math.max(0, Math.min(from, rows.length - vis));
        const h = vis + 5, x = b.w - w - 1, y = b.h - 3 - h; b.pop(x, y, w, h, "notifications", Noti.quietWord()); if (!L.length) b.put(x + 3, y + 2, "Nothing new", c.dim);
        rows.slice(from, from + vis).forEach((r, k) => {
            const yy = y + 2 + k; if (!r) return; if (Array.isArray(r)) { const e = b.put(x + 3, yy, K.fit(K.title(r[0].app), 40), c.lab, "", 1); if (r.length > 1) b.put(e + 1, yy, ` ${r.length} `, c.val, c.slab); return; }
            const i = L.indexOf(r), on = i === sel, bg = on ? c.hover : ""; if (on) b.fill(x + 1, yy, w - 2, 1, bg); b.put(x + 5, yy, K.fit([r.head, r.body].filter(Boolean).join("  "), w - 19), on ? c.lab : c.val, bg); b.put(x + w - 11, yy, K.padL(K.h12(Qt.formatTime(new Date(r.at), "HH:mm")), 8), c.dim, bg); b.click(x + 1, yy, w - 2, 1, () => { if (sel === i) { close(); Noti.openIt(r); } else sel = i; });
        });
        b.hints(x + 3, y + h - 2, [["enter", "open"], ["d", "remove"], ["a", "all of this app"], ["D", "everything"], ["q", "quiet"]]);
    }
    function key(k) {
        const L = [].concat(...groups()), n = L[sel]; if (move(k, L.length)) return true;
        if (k === "d" && n) Noti.drop([n.id]); else if (k === "a" && n) Noti.drop(L.filter(o => o.app === n.app).map(o => o.id)); else if (k === "D") Noti.drop(L.map(o => o.id)); else if (k === "q") Noti.cycleQuiet(); else if (k === "Enter" && n) { close(); Noti.openIt(n); } else return false; return true;
    }
}
