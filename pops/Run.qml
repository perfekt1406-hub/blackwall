import QtQuick
import Quickshell
import Quickshell.Io
import "../core"
import "../core/Calc.js" as Q
import "../engine/Cells.js" as K
Pop {
    id: p
    property string typed: ""
    FileView { path: Quickshell.stateDir + "/used.json"; blockLoading: true; printErrors: false; onAdapterUpdated: writeAdapter(); JsonAdapter { id: store; property var n: ({}) } }
    // other words people type for an app; the user's own list goes in alias.json next to the settings
    FileView { id: alias; path: Quickshell.stateDir + "/alias.json"; blockLoading: true; printErrors: false; watchChanges: true; onFileChanged: reload(); JsonAdapter { id: more; property var words: ({}) } }
    readonly property var cmds: [["notes", "write memo", "note"], ["clipboard", "copied paste history", "clipboard"], ["calendar", "agenda date to do reminder", "calendar"], ["notifications", "messages alerts", "notices"], ["sound", "volume output microphone", "sound"], ["wi-fi", "wifi network internet", "wifi"], ["bluetooth", "headphones devices", "bluetooth"], ["battery", "charge brightness", "battery"], ["top programs", "cpu memory slow task manager kill", "top"], ["settings", "preferences options theme", "settings"], ["wallpapers", "background picture", "walls"], ["record", "screen recording video", "record"], ["screenshot", "capture area copy text ocr", "!shot"], ["color", "colour picker hex", "!color"], ["weather", "forecast rain temperature", "weather"], ["jobs", "long running training build", "jobs"], ["power", "shut down restart reboot sleep lock", "power"]]
    readonly property var apps: DesktopEntries.applications.values.filter(a => !a.noDisplay && a.name)
    function open() { typed = ""; }
    function closed() { typed = ""; }
    function all() { const L = cmds.map(x => ({ name: x[0], words: x[1], kind: "cmd", go: () => { if (x[2][0] === "!") { close(); host.wantShot(x[2].slice(1)); } else host.show(x[2]); } })); for (const a of apps) L.push({ name: K.title(a.name), words: [a.genericName, (a.keywords || []).join(" "), more.words[a.id] || ""].filter(Boolean).join(" "), kind: "app", about: a.genericName || a.comment || "", id: a.id, go: () => { close(); Do.act("launch " + a.id, () => a.execute()); } }); return L; }
    function found() {
        const q = typed.trim(), by = (a, b) => (store.n[b.id || b.name] || 0) - (store.n[a.id || a.name] || 0) || a.name.localeCompare(b.name); const r = Q.answer(q); const job = /^job\s+(\S[\s\S]*)$/.exec(q); if (job) return [{ name: "start", about: job[1], kind: "job", go: () => { close(); Jobs.run(job[1]); Do.say(`Started ${job[1]}`); } }]; if (r !== null) return [{ name: r, about: "enter copies it", kind: "=", go: () => { close(); Do.run(["wl-copy", "--", r]); Do.say(`Copied ${r}`); } }];
        if (!q) return all().sort(by); return all().map(a => [Q.rank(q, a.name, a.words), a]).filter(z => z[0] < 9).sort((a, b) => a[0] - b[0] || by(a[1], b[1])).map(z => z[1]);
    }
    function go(a) { if (!a) return; if (a.kind === "app" || a.kind === "cmd") { const n = Object.assign({}, store.n), k = a.id || a.name; n[k] = (n[k] || 0) + 1; store.n = n; } a.go(); }
    function draw(b) {
        const L = found(), room = Math.min(14, b.h - 8), n = Math.max(1, Math.min(room, L.length)), w = Math.min(86, b.w - 2), h = n + 4, x = 1, y = b.h - 2 - h; sel = Math.max(0, Math.min(sel, L.length - 1)); const top = Math.max(0, sel - room + 1);
        b.pop(x, y, w, h, "run", L.length ? `${sel + 1} of ${L.length}` : ""); if (!L.length) b.put(x + 3, y + 1, "No match. Backspace to widen the search", c.dim);
        L.slice(top, top + n).forEach((a, k) => { const i = top + k, on = i === sel, yy = y + 1 + k, bg = on ? c.lab : ""; if (on) b.fill(x + 1, yy, w - 2, 1, bg); b.put(x + 3, yy, K.fit(a.name, 26), on ? c.ink : c.val, bg, on); b.put(x + 31, yy, K.fit(a.about || a.words, w - 40), on ? c.ink : c.dim, bg); b.put(x + w - 6, yy, a.kind, on ? c.ink : c.dim, bg); b.click(x + 1, yy, w - 2, 1, () => { sel = i; go(a); }); });
        b.put(x + 3, y + h - 2, ":", c.lab, "", 1); const e = b.put(x + 4, y + h - 2, K.clean(typed).slice(-(w - 10)), c.val); b.put(e, y + h - 2, " ", c.ink, c.lab);
    }
    function key(k) { const n = Math.max(1, found().length); if (k === "Escape") return false; if (k === "Enter") go(found()[sel]); else if (k === "Down" || k === "Tab") sel = (sel + 1) % n; else if (k === "Up" || k === "Backtab") sel = (sel + n - 1) % n; else if (k === "Backspace") { typed = typed.slice(0, -1); sel = 0; } else if (k.length === 1) { if (typed.length < 200) typed += k; sel = 0; } return true; }
}
