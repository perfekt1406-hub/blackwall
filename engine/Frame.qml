// Glass with corner marks and a name tab
import QtQuick
import "Cells.js" as K
import "../core"
import "."
Item {
    id: f
    property string name: ""
    property string title: ""
    property bool on: false
    readonly property color line: K.tone(on ? "#b8b8b8" : "w.30", Conf.theme)
    Glass { anchors.fill: parent }
    // corner marks: 3 cells across, the line in the middle of its cell as the box characters have it
    component Bar1: Rectangle { color: f.line }
    Bar1 { x: 4; y: 10; width: 20; height: 1 } Bar1 { x: 4; y: 10; width: 1; height: 10 }
    Bar1 { x: f.width - 24; y: 10; width: 20; height: 1 } Bar1 { x: f.width - 5; y: 10; width: 1; height: 10 }
    Bar1 { x: 4; y: f.height - 10; width: 20; height: 1 } Bar1 { x: 4; y: f.height - 20; width: 1; height: 10 }
    Bar1 { x: f.width - 24; y: f.height - 10; width: 20; height: 1 } Bar1 { x: f.width - 5; y: f.height - 20; width: 1; height: 10 }
    Grid {
        x: 32; width: Math.max(8, f.width - 64); height: 20; theme: Conf.theme; glow: Conf.fx
        property string k: f.name + f.title + f.on; onKChanged: redraw()
        paint: b => { const C = K.C, n = K.fit(f.name, Math.max(3, b.w - 4)), t = K.fit(f.title, Math.max(0, Math.min(60, b.w - n.length - 12))); b.put(0, 0, " " + n + " ", f.on ? C.ink : C.val, f.on ? C.lab : C.slab, 1); if (t.length > 3 && t.toLowerCase() !== n) b.put(b.w - t.length - 4, 0, t, C.dim); }
    }
}
