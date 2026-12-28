import QtQuick
import "../core"
import "../core/Parse.js" as P
import "../engine/Cells.js" as K
Pop {
    id: p
    Connections { target: Jobs; function onChanged() { if (p.active) p.host.redraw(); } }
    function open() { Procs.look(); Jobs.look(); }
    function draw(b) {
        const L = Jobs.list.slice(0, 10), w = 60, h = Math.max(1, L.length * 3) + 4, x = Math.max(1, Math.min(b.w - w - 1, (host.at.jobs ?? b.w) - 2)), y = b.h - 2 - h; sel = Math.max(0, Math.min(sel, L.length - 1)); b.pop(x, y, w, h, "jobs");
        if (!L.length) b.put(x + 3, y + 1, "Nothing running. Start one with: job <command>", c.dim);
        L.forEach((j, i) => { const yy = y + 1 + i * 3, on = i === sel, bg = on ? c.hover : "", t = P.span(j.secs), v = P.progress(j.line); if (on) b.fill(x + 1, yy, w - 2, 2, bg); b.put(x + 3, yy, K.fit(j.name, w - 8 - t.length), on ? c.lab : c.val, bg, on); b.put(x + w - 3 - t.length, yy, t, c.dim, bg);
            if (v >= 0) { b.bars(x + 3, yy + 1, 20, v); b.put(x + 24, yy + 1, K.padL(Math.floor(v), 3) + "%", c.val, bg); } const s = K.fit(j.off ? "paused" : j.mine ? j.line : "from a terminal", v >= 0 ? w - 33 : w - 6); b.put(v >= 0 ? x + w - 3 - s.length : x + 3, yy + 1, s, j.off ? c.lab : c.dim, bg); b.click(x + 1, yy, w - 2, 2, () => { sel = i; asked = ""; }); });
        const j = L[sel]; b.hints(x + 3, y + h - 2, j ? (j.mine ? [["enter", "output"]] : []).concat([["p", j.off ? "go on" : "pause"], ["x", asked === j.id ? "again to stop it" : "stop"]]) : [["esc", "close"]]);
    }
    function key(k) { const j = Jobs.list[sel]; if (k !== "x") asked = ""; if (move(k, Math.min(10, Jobs.list.length))) return true; if (k === "Tab" || k === "Backtab") { host.nextMenu(k === "Tab" ? 1 : -1); return true; } if (!j) return false; if (k === "p") Jobs.pause(j); else if (k === "x") twice(j.id, () => { Jobs.stop(j); Do.say(`Stopping ${j.name}`); }); else if (k === "Enter") { if (j.mine) { close(); Jobs.output(j); } } else return false; return true; }
}
