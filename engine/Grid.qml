// Shows a Cells.Buf. Set `paint` to a function that draws into the buffer it is given; call redraw() when data changes.
import QtQuick
import QtQuick.Effects
import "Cells.js" as Cells

Item {
    id: g
    property int cw: 8
    property int ch: 20
    property int cols: Math.floor(width / cw)
    property int rows: Math.max(0, Math.floor(height / ch))
    property string theme: "mono"
    property var paint: null
    property var buf: null
    property bool glow: false
    property bool queued: false
    property bool through: false        // presses that hit nothing go to what lies below
    // many changes in one go give one drawing
    function redraw() { if (!queued) { queued = true; Qt.callLater(draw); } }
    function draw() {
        queued = false; if (!paint || cols < 1 || rows < 1 || !visible) return;
        const b = new Cells.Buf(cols, rows); paint(b); buf = b;
        for (let y = 0; y < rows; y++) { const it = rep.itemAt(y); if (!it) continue; const r = b.row(y, theme); if (it.html !== r.html) it.html = r.html; const k = JSON.stringify(r.bgs); if (it.bgKey !== k) { it.bgKey = k; it.bgs = r.bgs; } }
    }
    onColsChanged: redraw()
    onRowsChanged: redraw()
    onThemeChanged: redraw()
    onVisibleChanged: redraw()
    Component.onCompleted: redraw()
    Item { id: sheet; anchors.fill: parent; layer.enabled: g.glow; layer.effect: MultiEffect { shadowEnabled: true; shadowBlur: 0.45; blurMax: 16; shadowOpacity: 0.55; shadowColor: Cells.tone("#ffffff", g.theme); shadowHorizontalOffset: 0; shadowVerticalOffset: 0; autoPaddingEnabled: false }
    Repeater {
        id: rep
        model: g.rows
        onItemAdded: g.redraw()
        Item {
            id: line
            required property int index
            property string html: ""
            property string bgKey: ""
            property var bgs: []
            y: index * g.ch; width: g.width; height: g.ch
            Repeater { model: line.bgs; Rectangle { required property var modelData; x: modelData.x * g.cw; width: modelData.w * g.cw; height: g.ch; color: modelData.c } }
            Text { textFormat: Text.StyledText; text: line.html; color: "#ffffff"; font.family: "Iosevka Nerd Font Mono"; font.pixelSize: 16; height: g.ch; verticalAlignment: Text.AlignVCenter; renderType: Text.NativeRendering }
        }
    }
    }
    MouseArea {
        anchors.fill: parent; acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
        onPressed: m => { if (g.through && !(g.buf && g.buf.at(Math.floor(m.x / g.cw), Math.floor(m.y / g.ch), false))) m.accepted = false; }
        property real turned: 0
        onClicked: m => { const r = g.buf ? g.buf.at(Math.floor(m.x / g.cw), Math.floor(m.y / g.ch), false) : null; if (r) { r.fn(m.button, Math.floor(m.x / g.cw) - r.x); g.redraw(); } }
        onWheel: w => { turned += w.angleDelta.y; const n = Math.trunc(turned / 120); if (!n) return; turned -= n * 120; const r = g.buf ? g.buf.at(Math.floor(w.x / g.cw), Math.floor(w.y / g.ch), true) : null; if (r) { r.wheel(n); g.redraw(); } }
    }
}
