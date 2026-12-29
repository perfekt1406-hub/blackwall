pragma Singleton
// To-dos per day: { "2026-12-28": [ { t: "14:00", s: "call mum", done: false, rung: false } ] }
import QtQuick
import Quickshell
import Quickshell.Io
import "Edit.js" as E
import "../engine/Cells.js" as K

Singleton {
    id: s
    property alias days: a.days
    property var shown: new Date()      // the day chosen on desktop 5
    signal rang(string text, string when)
    function key(d) { return Qt.formatDate(d, "yyyy-MM-dd"); }
    function of(d) { return days[key(d)] || []; }
    function put(d, L) { const o = Object.assign({}, days); if (L.length) o[key(d)] = L; else delete o[key(d)]; days = o; }
    function add(d, text) { const [t, w] = E.plan(text); if (!w) return; const past = t && key(d) === key(new Date()) && t <= Qt.formatTime(new Date(), "HH:mm"); put(d, of(d).concat([{ t: t, s: w, done: false, rung: !!past }]).sort((x, y) => (x.t || "99").localeCompare(y.t || "99"))); }
    function tick(d, i) { put(d, of(d).map((x, n) => n === i ? Object.assign({}, x, { done: !x.done }) : x)); }
    function drop(d, i) { put(d, of(d).filter((x, n) => n !== i)); }
    // what is due and has not rung; missed ones of the last week come at the next look
    function check() { const now = new Date(), today = key(now), hm = Qt.formatTime(now, "HH:mm"), from = key(new Date(now.getTime() - 7 * 864e5)); let hit = false; const o = Object.assign({}, days); for (const k in o) { if (k > today || k < from) continue; o[k] = o[k].map(x => { if (!x.t || x.done || x.rung || (k === today && x.t > hm)) return x; hit = true; rang(x.s, (k === today ? "" : k + " ") + K.h12(x.t)); return Object.assign({}, x, { rung: true }); }); } if (hit) days = o; }
    Timer { interval: 10000; running: true; repeat: true; triggeredOnStart: false; onTriggered: s.check() }
    FileView { path: Quickshell.stateDir + "/plans.json"; blockLoading: true; printErrors: false; watchChanges: true; onFileChanged: reload(); onAdapterUpdated: writeAdapter(); JsonAdapter { id: a; property var days: ({}) } }
}
