.pragma library
// A picture made of character cells. Widgets draw into a Buf with put/fill/box/...; Grid.qml shows it.
// Colours are written as greys; the theme turns them into its own hue when a row is built.
// No Qt in here, so test/ can run it on its own.

var C = { lab: "#ffffff", val: "#d2d2d2", dim: "#9a9a9a", low: "#6e6e6e", ink: "#000000", line: "w.30", slab: "w.15", hover: "w.12", off: "w.16" };
var THEMES = {
    mono: null,
    red: { lab: "#ff5663", val: "#f3d3d3", dim: "#c08a8c", low: "#8f4a50", graph: ["#ff5663", "#d63a49", "#9c2a37", "#661d27"], pane: "#0e0204" },
    blue: { lab: "#58a9ff", val: "#d2e0f3", dim: "#8aa2c2", low: "#46658f", graph: ["#58a9ff", "#3a83d6", "#2a5f9f", "#1d416c"], pane: "#02060f" },
    purple: { lab: "#b98aff", val: "#e2d6f5", dim: "#a592c4", low: "#6b5296", graph: ["#b98aff", "#9562e2", "#6d46aa", "#4a3174"], pane: "#080310" }
};
var GREYS = ["#ffffff", "#c4c4c4", "#8c8c8c", "#5e5e5e"];
var cache = {};

function hex2(v) { v = Math.max(0, Math.min(255, Math.round(v))); return (v < 16 ? "0" : "") + v.toString(16); }
function rgb(h) { return [1, 3, 5].map(function (i) { return parseInt(h.slice(i, i + 2), 16); }); }
function pane(theme) { var t = THEMES[theme]; return t ? t.pane : "#000000"; }
// "#rrggbb" grey, "w.30" white at 30 %, "lv0".."lv3" graph steps; anything else passes through
function tone(c, theme) {
    var key = theme + c; if (cache[key]) return cache[key];
    var T = THEMES[theme] || null, o = c, m;
    if ((m = /^lv(\d)$/.exec(c))) o = T ? T.graph[+m[1]] : GREYS[+m[1]];
    else if ((m = /^w(\.\d+)$/.exec(c))) o = "#" + hex2(parseFloat(m[1]) * 255) + (T ? T.lab : "#ffffff").slice(1);
    else if (T && /^#(..)\1\1$/.test(c)) {
        var g = parseInt(c.slice(1, 3), 16), st = [[0, "#000000"], [0x6e, T.low], [0x9a, T.dim], [0xd2, T.val], [0xff, T.lab]], i = 1;
        while (i < 4 && g > st[i][0]) i++;
        var f = (g - st[i - 1][0]) / (st[i][0] - st[i - 1][0]), P = rgb(st[i - 1][1]), Q = rgb(st[i][1]);
        o = "#" + P.map(function (p, n) { return hex2(p + (Q[n] - p) * f); }).join("");
    }
    return cache[key] = o;
}

function esc(s) { return s.replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;").replace(/ /g, "&nbsp;"); }
var DIGITS = { 0: [7,5,5,5,7], 1: [2,6,2,2,7], 2: [7,1,7,4,7], 3: [7,1,7,1,7], 4: [5,5,7,1,1], 5: [7,4,7,1,7], 6: [7,4,7,5,7], 7: [7,1,1,1,1], 8: [7,5,7,5,7], 9: [7,5,7,1,7], "-": [0,0,7,0,0], ":": [0,1,0,1,0] };
// words into lines of at most n cells, at most max lines
function wrap(s, n, max) { var o = [], l = ""; for (var w of clean(s).split(" ")) { if (l && l.length + 1 + w.length > n) { o.push(l); l = w; } else l = l ? l + " " + w : w; } if (l) o.push(l); if (o.length > max) o = o.slice(0, max - 1).concat([o.slice(max - 1).join(" ")]); return o.map(function (q) { return fit(q, n); }); }
function padL(s, n) { s = String(s); while (s.length < n) s = " " + s; return s; }
function padR(s, n) { s = String(s); while (s.length < n) s += " "; return s.slice(0, n); }
// what is safe in one cell: control characters and anything that is not exactly one cell wide becomes a stand-in
function cellChar(ch) {
    var c = ch.codePointAt(0);
    if (c < 32 || (c >= 127 && c < 160) || c === 0xad || (c >= 0x200b && c <= 0x200f) || (c >= 0x2028 && c <= 0x202e) || (c >= 0x2060 && c <= 0x206f) || c === 0xfeff || (c >= 0xfe00 && c <= 0xfe0f) || (c >= 0x300 && c <= 0x36f)) return "";
    if (wide(c)) return "\u25a1";
    return ch;
}
function wide(c) { return (c >= 0x1100 && c <= 0x115f) || (c >= 0x2e80 && c <= 0xa4cf) || (c >= 0xac00 && c <= 0xd7a3) || (c >= 0xf900 && c <= 0xfaff) || (c >= 0xfe30 && c <= 0xfe6f) || (c >= 0xff00 && c <= 0xff60) || (c >= 0xffe0 && c <= 0xffe6) || c >= 0x1f000; }
function clean(s) { var o = ""; for (var ch of String(s === undefined || s === null ? "" : s)) o += cellChar(ch); return o; }
// cut to n cells, with dots when something is missing
function fit(s, n) { var a = []; for (var ch of clean(s)) a.push(ch); return a.length <= n ? a.join("") : n < 3 ? a.slice(0, Math.max(0, n)).join("") : a.slice(0, n - 2).join("").replace(/ +$/, "") + ".."; }
var KEEP = { cpu: 1, gpu: 1, mem: 1, tmp: 1, net: 1, dsk: 1 };
function title(s) { return clean(s).split(" ").map(function (w) { return KEEP[w.toLowerCase()] ? w.toUpperCase() : w.toLowerCase(); }).join(" "); }
function level(v) { return v > 80 ? "lv0" : v > 55 ? "lv1" : v > 28 ? "lv2" : "lv3"; }

function Buf(w, h) { this.w = Math.max(0, w | 0); this.h = Math.max(0, h | 0); this.hot = []; this.panes = []; this.cells = []; for (var y = 0; y < this.h; y++) { var r = []; for (var x = 0; x < this.w; x++) r.push([" ", C.val, "", 0]); this.cells.push(r); } }
Buf.prototype = {
    // a pop-up: clears its place, asks for glass up to the frame line, swallows clicks
    pop: function (x, y, w, h, name, right) { this.fill(x, y, w, h); this.panes.push({ x: x, y: y, w: w, h: h }); this.box(x, y, w, h, name, right, true, true); this.click(x, y, w, h, function () {}); },
    put: function (x, y, s, fg, bg, bold, max) {
        if (max === undefined) max = 1e9; var row = this.cells[y];
        for (var ch of clean(s)) { if (max-- <= 0) break; if (row && x >= 0 && x < this.w) { var c = row[x]; c[0] = ch; c[1] = fg || C.val; if (bg) c[2] = bg; c[3] = bold ? 1 : 0; } x++; }
        return x;
    },
    fill: function (x, y, w, h, bg) { for (var j = y; j < y + h; j++) for (var i = Math.max(0, x); i < Math.min(this.w, x + w); i++) if (this.cells[j]) this.cells[j][i] = [" ", C.val, bg || "", 0]; },
    click: function (x, y, w, h, fn, wheel) { this.hot.push({ x: x, y: y, w: w, h: h, fn: fn, wheel: wheel || null }); },
    // the smallest area under the pointer wins, the later one on a tie
    at: function (x, y, wheel) { var best = null; for (var r of this.hot) if (x >= r.x && x < r.x + r.w && y >= r.y && y < r.y + r.h && (wheel ? r.wheel : r.fn) && (!best || r.w * r.h <= best.w * best.h)) best = r; return best; },
    // corners only for windows, a whole frame for pop-ups
    box: function (x, y, w, h, name, right, focus, whole) {
        var X = x + w - 1, Y = y + h - 1, c = focus ? "#b8b8b8" : C.line, i;
        if (whole) { for (i = x + 1; i < X; i++) { this.put(i, y, "─", c); this.put(i, Y, "─", c); } for (i = y + 1; i < Y; i++) { this.put(x, i, "│", c); this.put(X, i, "│", c); } }
        this.put(x, y, "┌──", c); this.put(X - 2, y, "──┐", c); this.put(x, Y, "└──", c); this.put(X - 2, Y, "──┘", c);
        name = fit(title(name || ""), w - 10);
        if (name) this.put(x + 4, y, " " + name + " ", focus ? C.ink : C.val, focus ? C.lab : whole ? "#2a2a2a" : C.slab, 1);
        if (right && w > name.length + right.length + 14) this.put(X - right.length - 7, y, " " + right + " ", C.dim, whole ? "#010101" : "");
    },
    bars: function (x, y, n, v) { for (var i = 0; i < n; i++) this.put(x + i, y, "▌", i < v / 100 * n ? C.lab : C.off); },
    meter: function (x, y, n, v) { var k = Math.round(v / 100 * n); for (var i = 0; i < n; i++) this.put(x + i, y, "▌", i < k ? level((i + 1) / n * 130) : "w.13"); },
    // big digits, 3 x 5 blocks each; one block is bw cells wide and bh rows high
    big: function (x, y, s, col, bw, bh) {
        bw = bw || 2; bh = bh || 1;
        for (var ch of String(s)) { var n = ch === ":" ? 1 : 3, D = DIGITS[ch] || [0, 0, 0, 0, 0]; for (var j = 0; j < 5; j++) for (var i = 0; i < n; i++) if (D[j] >> (n - 1 - i) & 1) this.fill(x + i * bw, y + j * bh, bw, bh, col || C.lab); x += n * bw + 2; }
        return x - 2;
    },
    // filled braille graph, 2 x 4 dots per cell, newest value on the right; down: it hangs from the top
    graph: function (x, y, w, h, data, max, col, down) {
        var L = down ? [0x01, 0x02, 0x04, 0x40] : [0x40, 0x04, 0x02, 0x01], R = down ? [0x08, 0x10, 0x20, 0x80] : [0x80, 0x20, 0x10, 0x08], n = w * 2, d = data.slice(-n); while (d.length < n) d.unshift(0); max = max || 100;
        for (var i = 0; i < w; i++) for (var j = 0; j < h; j++) { var b = (down ? j : h - 1 - j) * 4, bits = 0; for (var k = 0; k < 4; k++) { if (d[i * 2] / max * h * 4 > b + k) bits |= L[k]; if (d[i * 2 + 1] / max * h * 4 > b + k) bits |= R[k]; } if (bits) this.put(x + i, y + j, String.fromCharCode(0x2800 + bits), col || level((down ? j + 1 : h - j) / h * 100)); }
    },
    hints: function (x, y, L) { for (var p of L) { x = this.put(x, y, p[0] + " ", C.lab); x = this.put(x, y, p[1], C.dim) + 3; } return x; },
    text: function (y) { return this.cells[y].map(function (c) { return c[0]; }).join(""); },
    // one row ready to show: styled text, and the solid blocks behind it
    row: function (y, theme) {
        var out = "", run = "", key = null, k, bgs = [], last = null, r = this.cells[y];
        function end() { if (run) { var p = key.split("|"), t = "<font color=\"" + p[0] + "\">" + esc(run) + "</font>"; out += p[1] === "1" ? "<b>" + t + "</b>" : t; } run = ""; }
        for (var x = 0; x < this.w; x++) {
            var c = r[x]; k = (c[0] === " " ? (key || "#ffffff|0") : tone(c[1], theme) + "|" + c[3]); if (k !== key) { end(); key = k; } run += c[0];
            if (c[2]) { var b = tone(c[2], theme); if (last && last.c === b && last.x + last.w === x) last.w++; else bgs.push(last = { x: x, w: 1, c: b }); } else last = null;
        }
        end(); return { html: out, bgs: bgs };
    }
};
// "14:05" -> "2:05 pm", seconds too; times are kept as 24 hours and only shown like this
function h12(t) { var m = /^(\d{1,2})(:.*)?$/.exec(t || ""); return m ? (m[1] % 12 || 12) + (m[2] || "") + (m[1] % 24 < 12 ? " am" : " pm") : ""; }
