.pragma library
// Reading the kernel's text files. Pure functions, tested on their own.
function cpuTimes(t) { var m = /^cpu\s+(.+)$/m.exec(t); if (!m) return null; var v = m[1].trim().split(/\s+/).map(Number), all = v.slice(0, 8).reduce(function (a, b) { return a + b; }, 0); return { all: all, idle: v[3] + (v[4] || 0) }; }
function cpuLoad(a, b) { if (!a || !b || b.all <= a.all) return null; return Math.max(0, Math.min(100, 100 * (1 - (b.idle - a.idle) / (b.all - a.all)))); }
function memory(t) { function g(k) { var m = new RegExp("^" + k + ":\\s+(\\d+)", "m").exec(t); return m ? +m[1] / 1048576 : 0; } var all = g("MemTotal"), used = all - g("MemAvailable"); return { all: all, used: used, pct: all ? used / all * 100 : 0 }; }
// bytes in and out over real network cards
// bytes since `was` (the cards of an earlier look), card by card, so a card that comes or goes adds nothing. Real cards only: a VPN's bytes pass through them too. hostlink is one: IPv6 goes out over it. over: { card: the one under it }
function traffic(t, was, over) { var now = {}, r = { down: 0, up: 0, cards: {} }, k; t.split("\n").forEach(function (l) { var m = /^\s*((?:wl|en|eth|ww|usb|bnep|hostlink)[^:.\s]*):\s*(.+)$/.exec(l); if (!m) return; var v = m[2].trim().split(/\s+/).map(Number); now[m[1]] = [v[0], v[8]]; }); for (k in was) r.cards[k] = was[k]; for (k in now) { if (over && now[over[k]]) continue; var n = now[k], o = was && was[k] || n; r.down += n[0] >= o[0] ? n[0] - o[0] : n[0]; r.up += n[1] >= o[1] ? n[1] - o[1] : n[1]; r.cards[k] = n; } return r; }
function rate(b) { b = Math.max(0, b || 0); return b < 999.5e3 ? Math.round(b / 1e3) + "K" : b < 99.95e6 ? (b / 1e6).toFixed(1) + "M" : Math.round(b / 1e6) + "M"; }
// seconds until the clean shutdown at `stop` %, from seconds until empty
function untilStop(empty, pct, stop) { return pct > stop && empty > 0 ? Math.round(empty * (pct - stop) / pct) : 0; }
function hm(s) { var m = Math.floor(s / 60); return Math.floor(m / 60) + ":" + (m % 60 < 10 ? "0" : "") + m % 60; }
function clock(s) { s = Math.max(0, Math.floor(s || 0)); var h = Math.floor(s / 3600), m = Math.floor(s / 60) % 60, x = s % 60; return (h ? h + ":" + (m < 10 ? "0" : "") : "") + m + ":" + (x < 10 ? "0" : "") + x; }
// /proc/[pid]/stat, many at once: [{pid, name, ppid, ticks, start, rss}] ; the name may hold spaces and brackets
function stats(t) { var out = []; t.split("\n").forEach(function (l) { var a = l.indexOf("("), b = l.lastIndexOf(")"); if (a < 1 || b < a) return; var r = l.slice(b + 2).split(" "); if (r.length < 22) return; out.push({ pid: +l.slice(0, a), name: l.slice(a + 1, b), state: r[0], ppid: +r[1], tty: +r[4], ticks: +r[11] + +r[12], start: r[19], rss: +r[21] * 4096 }); }); return out; }
// programs, all their processes together, with CPU % since the last look (100 = one core)
function programs(now, before, secs, hz, names) {
    var old = {}, by = {}, out = []; (before || []).forEach(function (p) { old[p.pid + ":" + p.start] = p.ticks; });
    now.forEach(function (p) { if (!p.rss) return; var nm = (names && names[p.pid + ":" + p.start]) || p.name, g = by[nm]; if (!g) out.push(g = by[nm] = { name: nm, cpu: 0, mem: 0, pids: [], off: true }); var o = old[p.pid + ":" + p.start]; if (o !== undefined && secs > 0) g.cpu += Math.max(0, p.ticks - o) / hz / secs * 100; g.mem += p.rss; g.pids.push(p.pid + ":" + p.start); if (p.state !== "T") g.off = false; });
    return out;
}
function size(b) { return b < 1e9 ? Math.round(b / 1e6) + "M" : (b / 1e9).toFixed(1) + "G"; }
function span(s) { var m = Math.floor(s / 60); return m < 60 ? m + " min" : Math.floor(m / 60) + " h " + (m % 60 < 10 ? "0" : "") + m % 60 + " min"; }
// "MainThread", python, node and the like say nothing: use the script they run. cmd: words of the command line
var VAGUE = /^(MainThread|python[\d.]*|node|ruby|perl|java|bash|sh|zsh|electron[\d]*|bun|deno)$/;
function realName(name, cmd) {
    if (!VAGUE.test(name)) return name; var w = (cmd || []).filter(Boolean), i = 1, base = function (p) { return p.replace(/\/+$/, "").split("/").pop(); };
    while (i < w.length && w[i][0] === "-") { if (w[i] === "-m" && w[i + 1]) return w[i + 1]; if (w[i] === "-c" || w[i] === "-e") return base(w[0] || name); i++; }
    return base(w[i] || w[0] || name) || name;
}
// seconds until `stop` %, from when each percentage was first seen while unplugged: [[ms, pct], ...]
function leftByDrops(d, stop, nowMs) { if (d.length < 3) return 0; var a = d[Math.max(1, d.length - 11)], b = d[d.length - 1], drop = a[1] - b[1], secs = (b[0] - a[0]) / 1000; if (drop < 1 || secs <= 0) return 0; return Math.max(0, Math.round((b[1] - stop) * secs / drop - Math.min((nowMs - b[0]) / 1000, secs / drop))); }
// ---- weather (open-meteo) ----
var SKY = { 0: "clear", 1: "mostly clear", 2: "partly cloudy", 3: "cloudy", 45: "fog", 48: "freezing fog", 51: "light drizzle", 53: "drizzle", 55: "heavy drizzle", 56: "icy drizzle", 57: "icy drizzle", 61: "light rain", 63: "rain", 65: "heavy rain", 66: "icy rain", 67: "icy rain", 71: "light snow", 73: "snow", 75: "heavy snow", 77: "snow grains", 80: "showers", 81: "showers", 82: "heavy showers", 85: "snow showers", 86: "snow showers", 95: "thunderstorm", 96: "storm, hail", 99: "storm, hail" };
function sky(c) { return SKY[c] || "unknown"; }
function from8(d) { return ["north", "north east", "east", "south east", "south", "south west", "west", "north west"][Math.round((((d || 0) % 360) + 360) % 360 / 45) % 8]; }
// the date at the place of the weather
function dayAt(now, offset) { return new Date(now + offset * 1000).toISOString().slice(0, 10); }
// days from date a to date b, both "2026-12-28"
function daysTo(a, b) { return Math.round((Date.parse(b) - Date.parse(a)) / 864e5); }
// the first hour from hour number `from` on with a chance of rain worth naming: { date, hour, chance }, or null
function nextRain(h, from) { var a = h.precipitation_probability || [], t = h.time || []; for (var i = Math.max(0, from); i < a.length && i < t.length; i++) if (a[i] >= 30) return { date: t[i].slice(0, 10), hour: i % 24, chance: Math.round(a[i]) }; return null; }
// The answer of open-meteo.com. Now: temp, feels, sky, wind, dir, hum. all: the days it knows, past ones too, `at` is the place of today. null when it is not usable
function weather(text, now) {
    try {
        var j = JSON.parse(text), c = j.current, h = j.hourly, d = j.daily, off = j.utc_offset_seconds || 0; if (!c || !num(c.temperature_2m) || !h || !h.temperature_2m || h.temperature_2m.length < 24) return null;
        var u = now || Date.now(), today = dayAt(u, off), first = Math.max(0, d.time.indexOf(today)), hour = new Date(u + off * 1000).getUTCHours();
        var get = function (k, i) { return (d[k] || [])[i]; }, hours = function (k, i) { return (h[k] || []).slice(i * 24, i * 24 + 24); };
        var all = d.time.map(function (t, i) {
            var rain = hours("precipitation_probability", i), mm = hours("precipitation", i).map(function (v) { return v || 0; }), sum = get("precipitation_sum", i);
            return { day: t, sky: sky(get("weather_code", i)), lo: get("temperature_2m_min", i), hi: get("temperature_2m_max", i), rise: String(get("sunrise", i) || "").slice(11, 16), set: String(get("sunset", i) || "").slice(11, 16), wind: Math.round(get("wind_speed_10m_max", i) || 0), dir: from8(get("wind_direction_10m_dominant", i)),
                temps: hours("temperature_2m", i).filter(num), hums: hours("relative_humidity_2m", i).filter(num), mm: mm, sum: num(sum) ? sum : mm.reduce(function (a, b) { return a + b; }, 0),
                rain: rain.filter(num).length < 12 ? [] : rain.map(function (v) { return v || 0; }),       // the last day often has no chance yet
                next: nextRain(h, i * 24 + (i === first ? hour : 0)) };
        }).filter(function (x) { return num(x.lo) && num(x.hi); });
        all.forEach(function (x) { x.lo = Math.round(x.lo); x.hi = Math.round(x.hi); });
        var at = all.findIndex(function (x) { return x.day === d.time[first]; }); if (at < 0 || all[at].temps.length < 24) at = 0; if (!all[at] || all[at].temps.length < 24) return null;
        return { temp: Math.round(c.temperature_2m), feels: Math.round(c.apparent_temperature), sky: sky(c.weather_code), wind: Math.round(c.wind_speed_10m || 0), dir: from8(c.wind_direction_10m), hum: Math.round(c.relative_humidity_2m || 0), rise: all[at].rise, set: all[at].set, offset: off, at: at, all: all };
    } catch (e) { return null; }
}
function num(v) { return typeof v === "number" && isFinite(v); }
// 24 values to n, straight lines between them
function spread(a, n) { var o = []; for (var i = 0; i < n; i++) { var p = n < 2 ? 0 : i / (n - 1) * (a.length - 1), k = Math.floor(p), b = k + 1 < a.length ? a[k + 1] : a[k]; o.push(a[k] + (b - a[k]) * (p - k)); } return o; }
// ---- jobs ----
// started from a terminal: it or something above it has one
function fromTerminal(by, pid) { for (var i = 0, p = by[pid]; p && i < 40; i++, p = by[p.ppid]) if (p.tty) return true; return false; }
// found: { name: { since, last, pids, at } }; programs busy (100 % of a core) for `wait` ms become jobs, and end when all their processes are gone
function watchBusy(found, progs, now, wait) {
    var out = {}, ended = [], by = {}, n; progs.forEach(function (g) { by[g.name] = g; });
    for (n in found) { var f = found[n], g = by[n]; if (!g) { if (f.job) ended.push({ name: n, secs: f.secs }); continue; } var busy = g.cpu >= 90; if (busy) out[n] = { since: f.since, last: now, job: f.job || now - f.since >= wait, secs: g.secs, off: g.off, cpu: g.cpu }; else if (f.job || now - f.last < 60000) out[n] = { since: f.since, last: f.last, job: f.job, secs: g.secs, off: g.off, cpu: g.cpu }; }
    progs.forEach(function (g) { if (!out[g.name] && g.cpu >= 90 && g.term) out[g.name] = { since: now, last: now, job: false, secs: g.secs, off: g.off, cpu: g.cpu }; });
    return { found: out, ended: ended };
}
// "epoch 3 of 40", "3/40", "62%" in the last line of output -> 0..100, or -1
function progress(l) { l = String(l || "").replace(/\x1b\[[0-9;?]*[A-Za-z]/g, ""); var m = /(\d{1,3}(?:\.\d+)?)\s?%/.exec(l); if (m && +m[1] <= 100) return +m[1]; m = /(\d+)\s*(?:\/|of)\s*(\d+)/.exec(l); return m && +m[2] > 0 && +m[1] <= +m[2] ? +m[1] / +m[2] * 100 : -1; }
// ---- areas on the screen, in pixels ----
function area(x0, y0, x1, y1, W, H) { var x = Math.max(0, Math.min(x0, x1)), y = Math.max(0, Math.min(y0, y1)); return { x: Math.round(x), y: Math.round(y), w: Math.round(Math.max(1, Math.min(W, Math.max(x0, x1)) - x)), h: Math.round(Math.max(1, Math.min(H, Math.max(y0, y1)) - y)) }; }
function nudge(a, dx, dy, dw, dh, W, H) { var w = Math.max(10, Math.min(W, a.w + dw)), h = Math.max(10, Math.min(H, a.h + dh)); return { w: w, h: h, x: Math.max(0, Math.min(W - w, a.x + dx)), y: Math.max(0, Math.min(H - h, a.y + dy)) }; }
function hex(r, g, b) { return "#" + [r, g, b].map(function (v) { v = Math.max(0, Math.min(255, Math.round(v))); return (v < 16 ? "0" : "") + v.toString(16); }).join(""); }
function hsl(r, g, b) { r /= 255; g /= 255; b /= 255; var a = Math.max(r, g, b), i = Math.min(r, g, b), l = (a + i) / 2, d = a - i, s = d ? d / (1 - Math.abs(2 * l - 1)) : 0, u = !d ? 0 : a === r ? ((g - b) / d + 6) % 6 : a === g ? (b - r) / d + 2 : (r - g) / d + 4; return Math.round(u * 60) % 360 + ", " + Math.round(s * 100) + "%, " + Math.round(l * 100) + "%"; }
// bytes used today: the card's counter only ever grows, and starts again at 0 after a restart
function used(o, total, day) { var r = o && o.day === day ? { day: day, sum: o.sum, last: o.last } : { day: day, sum: 0, last: o ? o.last : total }; r.sum += total >= r.last ? total - r.last : total; r.last = total; return r; }
// colour of light at a temperature, as factors for red, green and blue (Tanner Helland's fit)
function kelvin(k) { var t = Math.max(1000, Math.min(6600, k)) / 100, f = function (v) { return Math.max(0, Math.min(1, v / 255)); }; return [1, f(99.4708025861 * Math.log(t) - 161.1195681661), t <= 19 ? 0 : t >= 66 ? 1 : f(138.5177312231 * Math.log(t - 10) - 305.0447927307)]; }
// load per core between two readings of /proc/stat
function cores(t) { var o = []; t.split("\n").forEach(function (l) { var m = /^cpu\d+\s+(.*)$/.exec(l); if (!m) return; var v = m[1].split(/\s+/).map(Number), all = 0; v.slice(0, 8).forEach(function (n) { all += n; }); o.push([all, v[3] + v[4]]); }); return o; }
function coreLoad(a, b) { return b.map(function (n, i) { var p = a && a[i]; return p && n[0] > p[0] ? Math.max(0, Math.min(100, 100 - (n[1] - p[1]) / (n[0] - p[0]) * 100)) : 0; }); }
// /proc/meminfo in GB, split up for the memory window; programs + cache + free = all
function ram(t) { function g(k) { var m = new RegExp("^" + k + ":\\s+(\\d+)", "m").exec(t); return m ? +m[1] / 1048576 : 0; } var all = g("MemTotal"), free = g("MemFree"), used = Math.max(0, all - g("MemAvailable")); return { all: all, used: used, cache: Math.max(0, all - used - free), free: free, swap: g("SwapTotal"), swapped: g("SwapTotal") - g("SwapFree") }; }
