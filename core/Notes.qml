pragma Singleton
// Notes are plain text files in ~/Notes, one per note. Deleting moves a file to ~/Notes/.trash.
import QtQuick
import Quickshell
import Quickshell.Io
import "Edit.js" as E

Singleton {
    id: s
    readonly property string dir: (Quickshell.env("HOME") || "") + "/Notes"
    property var files: []              // [{ path, at }], newest first
    property bool ready: false
    property var times: ({})            // file times at the last look
    property bool busy: false           // a note is open: look every 2 seconds for changes by other programs
    Timer { interval: 2000; running: s.busy; repeat: true; onTriggered: s.scan() }
    property var gone: null
    signal changed()
    signal outside(string path)         // changed by another program
    property int waiting: 0
    function view(path) { for (let i = 0; i < views.count; i++) { const v = views.objectAt(i); if (v && v.path === path) return v; } return null; }
    function text(path) { const v = view(path); return v ? v.body : ""; }
    function scan() { ls.running = true; }
    function save(path, t) { const v = view(path); if (!v || v.body === t) return; v.body = t; v.mine = t; v.setText(t); const f = files.find(x => x.path === path); if (f) f.at = Date.now(); changed(); }
    function freshPath(t) { const b = dir + "/" + E.file(t); let p = b + ".md", n = 2; while (files.some(f => f.path === p)) p = `${b}-${n++}.md`; return p; }
    // makes the folder first; the file appears in the list at once
    function create(t) { const p = freshPath(t); files = [{ path: p, at: Date.now() }].concat(files); mk.todo = mk.todo.concat([[p, t]]); const v = view(p); if (v) v.body = t; mk.running = true; changed(); return p; }
    function remove(path) { const f = files.find(x => x.path === path); if (!f) return; const t = `${dir}/.trash/${Date.now()}-${path.split("/").pop()}`; gone = { path: path, trash: t, name: E.name(text(path)), at: f.at }; files = files.filter(x => x !== f); mv.go(["sh", "-c", "mkdir -p \"$1/.trash\" && mv -n -- \"$2\" \"$3\"", "sh", dir, path, t]); changed(); }
    function undo() { const g = gone; if (!g) return null; gone = null; mv.go(["sh", "-c", "mv -n -- \"$1\" \"$2\"", "sh", g.trash, g.path]); return g.name; }
    Process {
        id: ls; running: true; command: ["sh", "-c", "cd \"$1\" 2>/dev/null || exit 0; for f in *.md *.txt; do [ -f \"$f\" ] && [ $(stat -c %s \"$f\") -lt 300000 ] && stat -c '%.6Y %n' -- \"$f\"; done | sort -rn | head -300", "sh", s.dir]
        stdout: StdioCollector { onStreamFinished: { const L = []; for (const l of text.split("\n")) { const i = l.indexOf(" "); if (i > 0) L.push({ path: s.dir + "/" + l.slice(i + 1), at: +l.slice(0, i) * 1000 }); } for (const [p, ] of mk.todo) if (!L.some(f => f.path === p)) L.unshift({ path: p, at: Date.now() }); const was = s.times, seen = {}; for (const f of L) { seen[f.path] = f.at; if (was[f.path] !== undefined && was[f.path] !== f.at) { const v = s.view(f.path); if (v) v.reload(); } } s.times = seen; s.files = L; s.ready = true; s.changed(); } }
    }
    Process { id: mk; property var todo: []; command: ["mkdir", "-p", s.dir]; onExited: code => { const T = todo; todo = []; if (code) { Do.say("Could not make the folder ~/Notes", true); return; } for (const [p, t] of T) { const v = s.view(p); if (v) { v.body = t; v.mine = t; v.setText(t); } } } }
    Process { id: mv; property var line: []; function go(c) { line = line.concat([c]); next(); } function next() { if (running || !line.length) return; command = line[0]; line = line.slice(1); running = true; } onExited: code => { if (code) Do.say("That note could not be moved", true); if (line.length) next(); else s.scan(); } }
    Instantiator {
        id: views; model: ScriptModel { values: s.files.map(f => f.path) }
        FileView {
            id: v
            required property var modelData
            property string body: ""
            property string mine: ""
            path: modelData; blockLoading: true; watchChanges: true; printErrors: false; atomicWrites: true
            onFileChanged: reload()
            onLoaded: { const t = text(); if (t !== body && t !== mine) { body = t; s.outside(path); s.changed(); } }
            onSaveFailed: Do.say("Could not save the note", true)
            Component.onCompleted: { if (loaded) body = text(); }
        }
    }
}
