import QtQuick
import "../core"
import "../core/Parse.js" as P
import "../engine/Cells.js" as K
Pop {
    id: p
    property int minute: 0
    Timer { interval: 20000; running: p.active; repeat: true; onTriggered: p.host.redraw() }
    watch: Wx.got + "|" + Wx.failed
    readonly property var digits: ({ 0: [7,5,5,5,7], 1: [2,6,2,2,7], 2: [7,1,7,4,7], 3: [7,1,7,1,7], 4: [5,5,7,1,1], 5: [7,4,7,1,7], 6: [7,4,7,5,7], 7: [7,1,1,1,1], 8: [7,5,7,5,7], 9: [7,5,7,1,7], "-": [0,0,7,0,0], ":": [0,1,0,1,0] })
    function big(b, x, y, s, col) { for (const ch of s) { const n = ch === ":" ? 1 : 3; digits[ch].forEach((v, j) => { for (let i = 0; i < n; i++) if (v >> (n - 1 - i) & 1) b.fill(x + i * 2, y + j, 2, 1, col); }); x += n * 2 + 2; } return x; }
    function draw(b) { const W = Wx.w, w = Math.min(92, b.w - 2), h = W ? 26 : 5, x = b.w - w - 1; b.pop(x, 1, w, h, "weather", K.fit(Wx.place.toLowerCase(), 24)); panel(b, x, 1, w, h); }
    // also drawn by the window on desktop 5, in whatever size that has
    function panel(b, x, y, w, h) {
        const W = Wx.w, gh = Math.max(2, Math.floor((h - 13) / 2)), mid = y + 10 + gh; if (!W) { b.put(x + 3, y + 2, Wx.failed ? "No weather right now. Trying again every 30 seconds" : "Asking for the weather", c.dim); return; }
        const e = big(b, x + 3, y + 2, String(W.temp), c.lab); b.put(e - 1, y + 2, "°C", c.val); const tx = Math.max(x + 18, e + 4); [[W.sky, c.lab], [`feels like ${W.feels}°`, c.val], [`wind ${W.wind} km/h, ${W.dir}`, c.val], [`humidity ${W.hum}%`, c.val], [`sun ${K.h12(W.rise)} to ${K.h12(W.set)}`, c.dim]].forEach((t, i) => b.put(tx, y + 2 + i, t[0], t[1], "", i === 0));
        if (w > 84) { const lo = Math.min(...W.days.map(d => d.lo)), hi = Math.max(...W.days.map(d => d.hi)), sc = 15 / Math.max(1, hi - lo), wx = x + w - 46; W.days.forEach((d, i) => { const yy = y + 2 + i, [Y, M, D] = d.day.split("-"); b.put(wx, yy, Qt.formatDate(new Date(+Y, M - 1, +D, 12), "ddd").toLowerCase(), c.dim); b.put(wx + 4, yy, K.fit(d.sky, 14), c.val); b.put(wx + 18, yy, K.padL(d.lo, 4) + "°", c.dim); for (let k = 0; k < 15; k++) b.put(wx + 24 + k, yy, "▌", k >= Math.floor((d.lo - lo) * sc) && k < Math.max(Math.floor((d.lo - lo) * sc) + 1, Math.round((d.hi - lo) * sc)) ? c.val : "w.13"); b.put(wx + 39, yy, K.padL(d.hi, 3) + "°", c.lab); }); }
        const gw = w - 6, gx = x + 3, mn = Math.min(...W.temps), mx = Math.max(...W.temps), pad = Math.max(1, (mx - mn) * 0.25), t = P.spread(W.temps, gw * 2).map(v => v - mn + pad); b.put(gx, y + 9, "temperature", c.dim); const room = gh / (gh - 1), tt = (mx - mn + pad) * room; b.graph(gx, y + 10, gw, gh, t, tt);      // the top row stays free for the number
        const wet = W.rain.some(v => v > 0), n = W.next, [Y, M, D] = n ? n.date.split("-") : [], next = n ? `next: ${n.day === 1 ? "tomorrow" : Qt.formatDate(new Date(+Y, M - 1, +D, 12), "dddd").toLowerCase()} around ${K.h12(String(n.hour))}, ${n.chance}%` : "none likely in the coming days";
        b.put(gx, mid, wet ? "chance of rain" : W.rain.length ? `0% rain today, ${next}` : "chance of rain, no numbers right now", c.dim); if (wet) b.graph(gx, mid + 1, gw, gh, P.spread(W.rain, gw * 2), 100 * room, "#7a7a7a");
        else if (W.hums.length > 1 && gw > 58) { b.put(gx + gw - 8, mid, "humidity", c.dim); b.graph(gx, mid + 1, gw, gh, P.spread(W.hums, gw * 2), 100 * room, "#7a7a7a"); }       // dry: the humidity in its place
        else for (let k = 0; k < gw; k++) b.put(gx + k, mid + gh, "⣀", "w.30");
        // the time of day at the place of the weather
        const u = new Date(Date.now() + W.offset * 1000), hr = u.getUTCHours() + u.getUTCMinutes() / 60, cx = gx + Math.round(Math.min(1, hr / 23) * (gw - 1)), s = ` ${K.h12(u.toISOString().slice(11, 16))} `, sx = Math.max(gx, Math.min(gx + gw - s.length, cx - Math.floor(s.length / 2))); for (let j = y + 10; j <= mid + gh; j++) if (j !== mid) b.put(cx, j, "│", c.lab, "", 1); b.fill(sx - 1, y + h - 2, s.length + 2, 1); b.put(sx, y + h - 2, s, c.ink, c.lab, 1);
        for (let k = 0; k < 24; k += 3) { const lx = gx + Math.round(k / 23 * (gw - 2)), l = (k % 12 || 12) + (k < 12 ? "a" : "p"); if (lx + l.length < sx || lx > sx + s.length) b.put(lx, y + h - 2, l, c.dim); }
        // the day's highest and lowest number, just above the graph where they are, beside the line of now
        const mark = (vals, at, top, full, unit) => { const r = P.spread(at, gw).map(v => Math.ceil(v / full * gh - 0.01)); for (const low of [true, false]) { const v = low ? Math.min(...vals) : Math.max(...vals); if (low && (v === Math.max(...vals) || unit === "% ")) continue; const l = Math.round(v) + unit.trim(), col = Math.round(vals.indexOf(v) / (vals.length - 1) * (gw - 1)); let lx = gx + Math.max(0, Math.min(gw - l.length, col - Math.floor(l.length / 2))); if (cx >= lx && cx < lx + l.length) lx = cx + 1 + l.length <= gx + gw ? cx + 1 : cx - l.length; const h = Math.max(...r.slice(lx - gx, lx - gx + l.length)); b.put(lx, top + Math.max(0, gh - 1 - h), l, c.lab, "", 1); } };
        mark(W.temps, W.temps.map(v => v - mn + pad), y + 10, tt, "°"); if (wet) mark(W.rain, W.rain, mid + 1, 100 * room, "% "); else if (W.hums.length > 1 && gw > 58) mark(W.hums, W.hums, mid + 1, 100 * room, "%");
    }
}
