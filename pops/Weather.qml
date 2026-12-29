// The weather now, and by scrolling (or j k, the arrows, a click on a day) the days before and after today.
import QtQuick
import "../core"
import "../core/Parse.js" as P
import "../engine/Cells.js" as K
Pop {
    id: p
    property int off: 0                 // days from today
    property real turned: 0
    Timer { interval: 20000; running: p.active; repeat: true; onTriggered: p.host.redraw() }
    watch: Wx.got + "|" + Wx.failed
    readonly property var digits: ({ 0: [7,5,5,5,7], 1: [2,6,2,2,7], 2: [7,1,7,4,7], 3: [7,1,7,1,7], 4: [5,5,7,1,1], 5: [7,4,7,1,7], 6: [7,4,7,5,7], 7: [7,1,1,1,1], 8: [7,5,7,5,7], 9: [7,5,7,1,7], "-": [0,0,7,0,0], ":": [0,1,0,1,0] })
    function big(b, x, y, s, col) { for (const ch of s) { const n = ch === ":" ? 1 : 3; digits[ch].forEach((v, j) => { for (let i = 0; i < n; i++) if (v >> (n - 1 - i) & 1) b.fill(x + i * 2, y + j, 2, 1, col); }); x += n * 2 + 2; } return x; }
    function open() { off = 0; }
    // ---- days: only those with all their hours can be shown
    function today() { const W = Wx.w, i = W.all.findIndex(d => d.day === P.dayAt(Date.now(), W.offset)); return i < 0 || W.all[i].temps.length < 24 ? W.at : i; }
    function there(n) { const d = Wx.w ? Wx.w.all[today() + n] : null; return !!d && d.temps.length === 24; }
    function go(n) { if (there(n)) off = n; host.redraw(); }
    // one day at a time, however hard a touchpad pushes
    function turn(n) { const t = Date.now(); if (t - turned < 100) return; turned = t; go(off + (n > 0 ? -1 : 1)); }
    function key(k) { const d = { j: 1, l: 1, Down: 1, Right: 1, k: -1, h: -1, Up: -1, Left: -1 }[k]; if (d) go(off + d); else if (k === "t") go(0); else return false; return true; }
    function fmt(day, f) { const [Y, M, D] = day.split("-"); return Qt.formatDate(new Date(+Y, M - 1, +D, 12), f).toLowerCase(); }
    // "tomorrow", "thursday" within a week, else "9 jan"
    function call(day, now, brief) { const n = P.daysTo(now, day); return n === 0 ? "today" : n === 1 ? "tomorrow" : n === -1 ? "yesterday" : fmt(day, Math.abs(n) > 6 ? "d MMM" : brief ? "ddd" : "dddd"); }
    function draw(b) { const W = Wx.w, w = Math.min(92, b.w - 2), h = W ? 26 : 5, x = b.w - w - 1; b.pop(x, 1, w, h, "weather", K.fit(Wx.place.toLowerCase(), 24)); panel(b, x, 1, w, h); }
    function panel(b, x, y, w, h) {
        const W = Wx.w, gh = Math.max(2, Math.floor((h - 13) / 2)), mid = y + 10 + gh; if (!W) { b.put(x + 3, y + 2, Wx.failed ? "No weather right now. Trying again every 30 seconds" : "Asking for the weather", c.dim); return; }
        b.click(x, y, w, h, () => {}, n => turn(n));
        const a = today(), o = there(off) ? off : 0, d = W.all[a + o], now = W.all[a].day, name = call(d.day, now), list = w > 84, wx = x + w - 43;
        // the numbers: of this moment, or of the whole day
        const e = big(b, x + 3, y + 2, String(o ? d.hi : W.temp), c.lab); b.put(e - 1, y + 2, "°C", c.val); const tx = Math.max(x + 18, e + 4), sun = [`sun ${K.h12(d.rise)} to ${K.h12(d.set)}`, c.dim];
        (o ? [[Math.abs(o) === 1 ? `${name}, ${fmt(d.day, "ddd d MMM")}` : fmt(d.day, "dddd d MMMM"), c.lab], [d.sky, c.val], [`high ${d.hi}°, low ${d.lo}°`, c.val], [`wind ${d.wind} km/h, ${d.dir}`, c.val], sun]
            : [[W.sky, c.lab], [`feels like ${W.feels}°`, c.val], [`wind ${W.wind} km/h, ${W.dir}`, c.val], [`humidity ${W.hum}%`, c.val], sun]).forEach((t, i) => b.put(tx, y + 2 + i, K.fit(t[0], (list ? wx - 1 : x + w - 2) - tx), t[1], "", i === 0));
        // the six days after it
        const L = list ? W.all.slice(a + o + 1, a + o + 7) : [], lo6 = Math.min(...L.map(d => d.lo)), sc = 12 / Math.max(1, Math.max(...L.map(d => d.hi)) - lo6);
        L.forEach((d, i) => {
            const yy = y + 2 + i, from = Math.floor((d.lo - lo6) * sc), to = Math.max(from + 1, Math.round((d.hi - lo6) * sc)); b.put(wx, yy, fmt(d.day, "ddd"), c.dim); b.put(wx + 4, yy, K.fit(d.sky, 14), c.val); b.put(wx + 18, yy, K.padL(d.lo, 4) + "°", c.dim); for (let k = 0; k < 12; k++) b.put(wx + 24 + k, yy, "▌", k >= from && k < to ? c.val : "w.13"); b.put(wx + 36, yy, K.padL(d.hi, 3) + "°", c.lab);
            if (there(o + 1 + i)) b.click(wx, yy, 40, 1, () => go(o + 1 + i));
        });
        // the way to other days
        const gw = w - 11, gx = x + 8, nav = [[o - 1, "‹ ", ""], [0, "", ""], [o + 1, "", " ›"]].filter(([n], i) => there(n) && (i !== 1 || Math.abs(o) > 1)).map(([n, l, r]) => [n, l + call(W.all[a + n].day, now, true) + r]); let nx = gx + gw - nav.reduce((s, t) => s + t[1].length, 0) - 3 * Math.max(0, nav.length - 1);
        if (nx > x + 16) for (const [n, s] of nav) { b.put(nx, y + 9, s, c.val); b.click(nx - 1, y + 9, s.length + 2, 1, () => go(n)); nx += s.length + 3; }
        // the graphs. The axis: the highest and lowest of the day, each at its height
        const axis = (top, full, hi, lo, unit, base, digits) => { const row = v => top + gh - Math.max(1, Math.min(gh, Math.round((v - base) / full * gh))), say = v => (v && digits ? v.toFixed(digits) : Math.round(v)) + unit; b.put(x + 3, row(hi), K.padL(say(hi), 4), c.val); if (row(lo) !== row(hi)) b.put(x + 3, row(lo), K.padL(say(lo), 4), c.dim); };
        const span = (vals, top, unit) => { const lo = Math.min(...vals), hi = Math.max(...vals), pad = Math.max(1, (hi - lo) * 0.25), full = hi - lo + pad; b.graph(gx, top, gw, gh, P.spread(vals, gw * 2).map(v => v - lo + pad), full); axis(top, full, hi, lo, unit, lo - pad); };
        b.put(x + 3, y + 9, "temperature", c.dim); span(d.temps, y + 10, "°");
        const past = o < 0, most = Math.round(Math.max(0, ...d.rain)), wet = past ? d.sum >= 0.05 : most >= 10, on = Math.abs(o) < 2 ? name : "on " + name, n = d.next;
        const head = past ? (wet ? `rain, mm an hour, ${d.sum.toFixed(1)} mm in all` : `0 mm of rain ${on}`) : wet ? "chance of rain" : d.rain.length ? `${most}% rain ${on}${n ? `, next: ${call(n.date, now)} around ${K.h12(String(n.hour))}, ${n.chance}%` : there(o + 1) ? ", none likely in the days after" : ""}` : "chance of rain, not known yet"; b.put(x + 3, mid, head, c.dim);
        if (wet && past) { const hi = Math.max(...d.mm); b.graph(gx, mid + 1, gw, gh, P.spread(d.mm, gw * 2), Math.max(0.5, hi)); axis(mid + 1, Math.max(0.5, hi), hi, 0, "", 0, 1); }
        else if (wet) { b.graph(gx, mid + 1, gw, gh, P.spread(d.rain, gw * 2), 100); axis(mid + 1, 100, Math.max(...d.rain), 0, "%", 0); }
        else if (d.hums.length === 24 && head.length + 11 < w - 6) { b.put(gx + gw - 8, mid, "humidity", c.dim); span(d.hums, mid + 1, "%"); }       // dry, or hardly a chance: the humidity in its place
        else for (let k = 0; k < gw; k++) b.put(gx + k, mid + gh, "⣀", "w.30");
        // the time of day at the place of the weather
        let from = 0, to = -9;
        if (!o) { const u = new Date(Date.now() + W.offset * 1000), hr = u.getUTCHours() + u.getUTCMinutes() / 60, cx = gx + Math.round(Math.min(1, hr / 23) * (gw - 1)), s = ` ${K.h12(u.toISOString().slice(11, 16))} `; from = Math.max(gx, Math.min(gx + gw - s.length, cx - Math.floor(s.length / 2))); to = from + s.length; for (let j = y + 10; j <= mid + gh; j++) if (j !== mid) b.put(cx, j, "│", c.lab, "", 1); b.put(from, y + h - 2, s, c.ink, c.lab, 1); }
        for (let k = 0; k < 24; k += 3) { const lx = gx + Math.round(k / 23 * (gw - 2)), l = (k % 12 || 12) + (k < 12 ? "a" : "p"); if (lx + l.length < from || lx > to) b.put(lx, y + h - 2, l, c.dim); }
    }
    // the same day as a flat strip for desktop 5: the numbers, the day hour by hour, the days after it
    function strip(b) {
        const W = Wx.w; if (!W) { b.put(1, 1, Wx.failed ? "No weather right now. Trying again every 30 seconds" : "Asking for the weather", c.dim); return; } b.click(0, 0, b.w, b.h, () => {}, n => turn(n));
        const a = today(), o = there(off) ? off : 0, d = W.all[a + o], now = W.all[a].day, name = call(d.day, now), list = b.w > 110, right = list ? b.w - 40 : b.w - 1, gx = 47, gw = right - gx - (list ? 4 : 0);
        const e = big(b, 1, 1, String(o ? d.hi : W.temp), c.lab); b.put(e - 1, 1, "°C", c.val); const tx = Math.max(15, e + 3);
        (o ? [[name, c.lab], [d.sky, c.val], [`high ${d.hi}°, low ${d.lo}°`, c.val], [`wind ${d.wind} km/h, ${d.dir}`, c.val]] : [[W.sky, c.lab], [`feels like ${W.feels}°`, c.val], [`wind ${W.wind} km/h, ${W.dir}`, c.val], [`humidity ${W.hum}%`, c.val]]).concat([[`sun ${K.h12(d.rise)} to ${K.h12(d.set)}`, c.dim]]).forEach((t, i) => b.put(tx, 1 + i, K.fit(t[0], gx - 7 - tx), t[1], "", i === 0));
        const past = o < 0, most = Math.round(Math.max(0, ...d.rain)), wet = past ? d.sum >= 0.05 : most >= 10, on = Math.abs(o) < 2 ? name : "on " + name, n = d.next;
        const said = past ? (wet ? `${d.sum.toFixed(1)} mm of rain ${on}` : `0 mm of rain ${on}`) : !d.rain.length ? "chance of rain not known yet" : wet ? `${most}% rain ${on}` : `${most}% rain ${on}${n ? `, next ${call(n.date, now, true)} around ${K.h12(String(n.hour)).replace(" ", "\u00a0")}, ${n.chance}%` : ""}`; K.wrap(said, gx - 8, 2).forEach((l, i) => b.put(1, 7 + i, l, c.val));
        // two graphs, each with its highest and lowest value at their heights
        const gh = Math.max(2, Math.floor((b.h - 5) / 2)), graph = (y, vals, unit, base, full) => { const hi = Math.max(...vals), lo = Math.min(...vals), row = v => y + gh - Math.max(1, Math.min(gh, Math.round((v - base) / full * gh))), say = v => Math.round(v * 10) / 10 + unit; b.graph(gx, y, gw, gh, P.spread(vals, gw * 2).map(v => v - base), full); b.put(gx - 6, row(hi), K.padL(say(hi), 5), c.val); if (row(lo) !== row(hi)) b.put(gx - 6, row(lo), K.padL(say(lo), 5), c.dim); }, span = (y, vals, unit) => { const lo = Math.min(...vals), hi = Math.max(...vals), pad = Math.max(1, (hi - lo) * .25); graph(y, vals, unit, lo - pad, hi - lo + pad); }, whole = v => v.map(x => Math.round(x));
        b.put(gx, 1, "temperature", c.dim); span(2, whole(d.temps), "°"); const m = 2 + gh;
        if (wet) { b.put(gx, m, past ? "rain, mm an hour" : "chance of rain", c.dim); past ? graph(m + 1, d.mm, "", 0, Math.max(.5, ...d.mm)) : graph(m + 1, d.rain, "%", 0, 100); } else if (d.hums.length === 24) { b.put(gx, m, "humidity", c.dim); span(m + 1, whole(d.hums), "%"); }
        const ax = m + 1 + gh; let from = 0, to = -9; if (!o) { const u = new Date(Date.now() + W.offset * 1000), hr = u.getUTCHours() + u.getUTCMinutes() / 60, cx = gx + Math.round(Math.min(1, hr / 23) * (gw - 1)), s = " now "; from = Math.max(gx, Math.min(gx + gw - s.length, cx - 2)); to = from + s.length; for (let j = 2; j < ax; j++) if (j !== m) b.put(cx, j, "│", c.lab, "", 1); b.put(from, ax, s, c.ink, c.lab, 1); }
        for (let k = 0; k < 24; k += 6) { const lx = gx + Math.round(k / 23 * (gw - 2)), l = (k % 12 || 12) + (k < 12 ? "a" : "p"); if (lx + l.length < from || lx > to) b.put(lx, ax, l, c.dim); }
        // to other days: a click here or on a day, the wheel, j and k
        let nx = 1; for (const [k, l, r] of [[o - 1, "‹ ", ""], [o + 1, "", " ›"]]) if (there(k)) { const s = l + call(W.all[a + k].day, now, true) + r; b.put(nx, b.h - 1, s, c.val); b.click(nx - 1, b.h - 1, s.length + 2, 1, () => go(k)); nx += s.length + 3; }
        if (!list) return; const L = W.all.slice(a + o + 1, a + o + Math.min(8, b.h - 1)), lo = Math.min(...L.map(q => q.lo)), sc = 12 / Math.max(1, Math.max(...L.map(q => q.hi)) - lo);
        L.forEach((q, i) => { const y = 1 + i, f = Math.floor((q.lo - lo) * sc), t = Math.max(f + 1, Math.round((q.hi - lo) * sc)); b.put(right, y, fmt(q.day, "ddd"), c.dim); b.put(right + 4, y, K.fit(q.sky, 13), c.val); b.put(right + 17, y, K.padL(q.lo, 4) + "°", c.dim); for (let k = 0; k < 12; k++) b.put(right + 23 + k, y, "▌", k >= f && k < t ? c.val : "w.13"); b.put(right + 35, y, K.padL(q.hi, 3) + "°", c.lab); if (there(o + 1 + i)) b.click(right, y, 40, 1, () => go(o + 1 + i)); });
    }
}
