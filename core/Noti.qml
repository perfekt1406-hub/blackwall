pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Services.Notifications
import "../engine/Cells.js" as K

Singleton {
    id: s
    property var list: []               // newest first: { id, app, head, body, at, urgent, n (the live one, or null) }
    property var toasts: []
    property bool quiet: false
    property real quietTill: 0          // 0 with quiet on: until switched off
    signal changed()
    onListChanged: changed()
    onToastsChanged: changed()
    onQuietChanged: changed()
    onQuietTillChanged: changed()
    function plain(t) { return K.clean(String(t || "").replace(/<br\s*\/?>|\n/gi, " ").replace(/<\/?[a-z][^>]*>/gi, "").replace(/&lt;/g, "<").replace(/&gt;/g, ">").replace(/&quot;/g, "\"").replace(/&#39;|&apos;/g, "'").replace(/&amp;/g, "&")).replace(/ +/g, " ").trim(); }
    function cycleQuiet() { if (!quiet) { quietTill = Date.now() + 36e5; quiet = true; } else if (quietTill) quietTill = 0; else quiet = false; }
    function quietWord() { return !quiet ? "" : quietTill ? `quiet for ${Math.max(1, Math.ceil((quietTill - Date.now()) / 6e4))} min` : "quiet until switched off"; }
    function show(e) { if (quiet && !e.urgent) return; toasts = [Object.assign({}, e, { till: e.urgent ? 0 : Date.now() + 6000 })].concat(toasts.filter(t => t.id !== e.id)).slice(0, 5); }
    function hide(id) { toasts = toasts.filter(t => t.id !== id); }
    // from the shell itself: reminders, finished jobs
    property int own: -1
    function tell(app, head, body, urgent) { const e = { id: own--, app: app, head: head, body: body || "", at: Date.now(), urgent: !!urgent, n: null }; list = [e].concat(list).slice(0, 200); show(e); }
    function drop(ids) { const L = list.concat(toasts).filter(e => ids.includes(e.id)); list = list.filter(e => !ids.includes(e.id)); toasts = toasts.filter(e => !ids.includes(e.id)); const once = {}; for (const e of L) if (e.n && !once[e.id]) { once[e.id] = 1; e.n.dismiss(); } }
    function openIt(e) { const n = e.n, a = n ? n.actions.find(x => x.identifier === "default") || n.actions[0] : null; if (a) a.invoke(); drop([e.id]); }
    function lost(id) { list = list.map(e => e.id === id ? Object.assign({}, e, { n: null }) : e); hide(id); }
    function take(n, first) {
        const e = { id: n.id, app: plain(n.appName) || "app", head: plain(n.summary), body: plain(n.body), at: Date.now(), urgent: n.urgency === NotificationUrgency.Critical, n: n, bar: n.hints && n.hints.value !== undefined ? Math.max(0, Math.min(100, Number(n.hints.value) || 0)) : -1 };
        if (!n.transient) list = [e].concat(list.filter(x => x.id !== n.id)).slice(0, 200); show(e);
    }
    NotificationServer {
        keepOnReload: true; actionsSupported: true; bodySupported: true; persistenceSupported: true
        onNotification: n => { n.tracked = true; const id = n.id; n.closed.connect(() => s.lost(id)); const again = () => Qt.callLater(s.take, n); n.summaryChanged.connect(again); n.bodyChanged.connect(again); n.hintsChanged.connect(again); s.take(n); }
    }
    Timer { interval: 500; repeat: true; running: s.toasts.length > 0 || s.quietTill > 0; onTriggered: { const t = Date.now(); if (s.toasts.some(e => e.till && e.till <= t)) s.toasts = s.toasts.filter(e => !e.till || e.till > t); if (s.quietTill && t > s.quietTill) { s.quietTill = 0; s.quiet = false; } } }
    Connections { target: Plans; function onRang(text, when) { s.tell("calendar", text, when, true); } }
}
