.pragma library
// + - * / ^ and brackets, read by hand: nothing typed is ever run as code
var U = { mm: ["len", .001], cm: ["len", .01], m: ["len", 1], km: ["len", 1000], "in": ["len", .0254], ft: ["len", .3048], mi: ["len", 1609.344], nm: ["len", 1852], g: ["mass", 1], kg: ["mass", 1000], oz: ["mass", 28.349523125], lb: ["mass", 453.59237], kb: ["data", 1e3], mb: ["data", 1e6], gb: ["data", 1e9], tb: ["data", 1e12], s: ["time", 1], min: ["time", 60], h: ["time", 3600], d: ["time", 86400] };
function neat(v) { return isFinite(v) ? String(+v.toPrecision(10)) : null; }
function sum(s) {
    var T = s.match(/\d*\.?\d+|[-+*\/^()]/g) || [], i = 0; if (s.length > 200 || T.join("") !== s.replace(/\s/g, "") || !/\d\s*[-+*\/^]\s*[\d(.-]|\)/.test(s)) return null;
    function atom() { var t = T[i++]; if (t === "-") return -power(); if (t === "(") { var v = add(); if (T[i++] !== ")") throw 0; return v; } if (!/\d/.test(t || "")) throw 0; return +t; }
    function power() { var a = atom(); if (T[i] === "^") { i++; return Math.pow(a, power()); } return a; }
    function mul() { var a = power(); while (T[i] === "*" || T[i] === "/") a = T[i++] === "*" ? a * power() : a / power(); return a; }
    function add() { var a = mul(); while (T[i] === "+" || T[i] === "-") a = T[i++] === "+" ? a + mul() : a - mul(); return a; }
    try { var v = add(); return i === T.length ? neat(v) : null; } catch (e) { return null; }
}
function answer(s) {
    s = s.trim().toLowerCase(); var m = /^(-?\d*\.?\d+)\s*([a-z]+)\s+(?:in|to)\s+([a-z]+)$/.exec(s); if (!m) return sum(s); var v = +m[1], a = m[2], b = m[3];
    if (a === "c" && b === "f") return neat(v * 1.8 + 32) + " f"; if (a === "f" && b === "c") return neat((v - 32) / 1.8) + " c";
    var A = U.hasOwnProperty(a) && U[a], B = U.hasOwnProperty(b) && U[b]; return A && B && A[0] === B[0] ? neat(v * A[1] / B[1]) + " " + b : null;
}
// launcher order: how well `q` fits an app { name, words }, lower is better, 9 is not at all
function rank(q, name, words) { q = q.toLowerCase(); var n = name.toLowerCase(), w = words.toLowerCase(), all = (n + " " + w).split(/[\s:,;._-]+/); if (n === q) return 0; if (n.indexOf(q) === 0) return 1; if (w.split(/[\s:,;]+/).indexOf(q) >= 0) return 2; if (all.some(function (z) { return z.indexOf(q) === 0; })) return 3; return n.indexOf(q) > 0 ? 4 : 9; }
