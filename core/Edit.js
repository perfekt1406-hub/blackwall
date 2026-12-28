.pragma library
// A small text editor without a screen: lines, a cursor, one key at a time.
function Doc(text) { this.t = String(text || "").replace(/\r/g, "").split("\n"); this.y = this.t.length - 1; this.x = this.t[this.y].length; }
Doc.prototype = {
    text: function () { return this.t.join("\n"); },
    insert: function (s) { var p = s.replace(/\r/g, "").replace(/\t/g, "  ").split("\n"), L = this.t[this.y], rest = L.slice(this.x); p[0] = L.slice(0, this.x) + p[0]; this.x = p[p.length - 1].length; p[p.length - 1] += rest; Array.prototype.splice.apply(this.t, [this.y, 1].concat(p)); this.y += p.length - 1; },
    back: function () { var t = this.t, L = t[this.y]; if (this.x) { var a = chars(L.slice(0, this.x)); a.pop(); var n = a.join(""); t[this.y] = n + L.slice(this.x); this.x = n.length; } else if (this.y) { this.x = t[this.y - 1].length; t[this.y - 1] += L; t.splice(this.y, 1); this.y--; } },
    del: function () { var t = this.t, L = t[this.y]; if (this.x < L.length) { var r = chars(L.slice(this.x)); r.shift(); t[this.y] = L.slice(0, this.x) + r.join(""); } else if (this.y < t.length - 1) t[this.y] += t.splice(this.y + 1, 1)[0]; },
    enter: function () { var m = /^(\s*- (\[[ x]\] )?)(.*)$/i.exec(this.t[this.y]); if (m && !m[3] && this.x === this.t[this.y].length) { this.t[this.y] = ""; this.x = 0; } else this.insert("\n" + (m && this.x >= m[1].length ? m[1].replace(/\[x\]/i, "[ ]") : "")); },
    // true when the text changed, false when only the cursor moved, null when the key means nothing here
    key: function (k) {
        var t = this.t, L = t[this.y], pair = function (s, i) { var c = s.charCodeAt(i); return c >= 0xd800 && c < 0xdc00 ? 2 : 1; };
        if (k === "Enter") this.enter(); else if (k === "Backspace") this.back(); else if (k === "Delete") this.del(); else if (k === "Tab") this.insert("  ");
        else if (k === "Left") { if (this.x) this.x -= this.x > 1 ? pair(L, this.x - 2) : 1; else if (this.y) this.x = t[--this.y].length; return false; }
        else if (k === "Right") { if (this.x < L.length) this.x += pair(L, this.x); else if (this.y < t.length - 1) { this.y++; this.x = 0; } return false; }
        else if (k === "Up") { if (this.y) this.x = Math.min(this.x, t[--this.y].length); else this.x = 0; return false; }
        else if (k === "Down") { if (this.y < t.length - 1) this.x = Math.min(this.x, t[++this.y].length); else this.x = L.length; return false; }
        else if (k === "Home") { this.x = 0; return false; } else if (k === "End") { this.x = L.length; return false; }
        else if (chars(k).length === 1) this.insert(k); else return null; return true;
    },
    // rows for a width: [line, first character, text]
    wrap: function (w) { var R = []; w = Math.max(1, w); this.t.forEach(function (s, l) { var a = 0; do { var e = s.length; if (e - a > w) { var k = s.lastIndexOf(" ", a + w); e = k > a ? k + 1 : a + w; } R.push([l, a, s.slice(a, e)]); a = e; } while (a < s.length); }); return R; },
    rowOf: function (R) { for (var i = 0; i < R.length; i++) if (R[i][0] === this.y && this.x >= R[i][1] && (this.x < R[i][1] + R[i][2].length || !R[i + 1] || R[i + 1][0] !== this.y)) return i; return 0; }
};
// whole symbols: Qt's Array.from cuts an emoji in two
function chars(s) { return String(s).match(/[\ud800-\udbff][\udc00-\udfff]|[\s\S]/g) || []; }
function name(text) { var L = String(text).split("\n").filter(function (l) { return l.trim(); })[0] || ""; return L.replace(/^#+\s*/, "").trim() || "empty note"; }
function file(text) { return name(text).toLowerCase().replace(/[^a-z0-9]+/g, "-").replace(/^-+|-+$/g, "").slice(0, 40) || "note"; }
// "14:00 call mum", "2pm call mum" -> ["14:00", "call mum"]
function plan(s) { var a = /^(\d{1,2})(?:[:.](\d\d))?\s*([ap])m\s+(.+)$/i.exec(s.trim()); if (a && +a[1] > 0 && +a[1] < 13 && +(a[2] || 0) < 60) return [("0" + (a[1] % 12 + (/p/i.test(a[3]) ? 12 : 0))).slice(-2) + ":" + (a[2] || "00"), a[4].trim()]; var m = /^(\d{1,2})[:.](\d\d)\s+(.+)$/.exec(s.trim()); if (m && +m[1] < 24 && +m[2] < 60) return [("0" + m[1]).slice(-2) + ":" + m[2], m[3].trim()]; return ["", s.trim()]; }
