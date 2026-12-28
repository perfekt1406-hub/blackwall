// The screen is taken once and shown frozen; the area, the text reading and the colour picker all work on that picture.
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import "../engine"
import "../engine/Cells.js" as K
import "../core"
import "../core/Parse.js" as P

PanelWindow {
    id: win
    property string mode: ""            // "", "shot", "record", "color"
    property var a: ({ x: 0, y: 0, w: 100, h: 100 })
    property point pick: Qt.point(0, 0)
    property string file: ""
    property string pic: ""
    property int nr: 0
    property bool big: false
    readonly property string dir: (Quickshell.env("XDG_RUNTIME_DIR") || "/tmp") + "/tui"
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore; color: "transparent"; visible: mode !== "" && pic !== ""
    WlrLayershell.namespace: "tui-shot"; WlrLayershell.layer: WlrLayer.Overlay; WlrLayershell.keyboardFocus: visible ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    function start(m) { if (mode) return; const W = screen.width, H = screen.height; mode = m; pic = ""; strokes = []; stroke = null; drawing = false; a = P.area(W * .3, H * .25, W * .7, H * .67, W, H); pick = Qt.point(Math.round(W / 2), Math.round(H / 2)); nr++; file = `${dir}/screen-${nr}.png`; wait.restart(); }
    function stop() { if (!mode) return; mode = ""; pic = ""; px.unloadImage("file://" + file); Quickshell.execDetached(["rm", "-f", file]); }
    Timer { id: wait; interval: 120; onTriggered: { grab.command = ["sh", "-c", "mkdir -p -m 700 \"$1\" && exec grim -o \"$2\" -l 1 \"$3\"", "sh", win.dir, win.screen.name, win.file]; grab.running = true; } }     // our own pop-up is gone by then
    Process { id: grab; onExited: code => { if (code) { win.mode = ""; Do.say("Could not take a picture of the screen", true); return; } win.pic = "file://" + win.file; if (win.mode === "color") px.loadImage(win.pic); else grid.redraw(); } }
    readonly property string geo: { const s = Screen.devicePixelRatio; return `${Math.round(a.w * s)}x${Math.round(a.h * s)}+${Math.round(a.x * s)}+${Math.round(a.y * s)}`; }
    // the picture is cut out before the frozen copy is thrown away
    function cut(then, said) { const f = file, ink2 = marks(); mode = ""; pic = ""; Do.note(`cut ${geo} ${then}`); work.said = said; work.kind = then; work.command = ["sh", "-c", `dir=$1 pic=$2 geo=$3 how=$4 name=$5; shift 5; out=$(mktemp "$dir/cut-XXXXXX.png"); magick "$pic" "$@" -crop "$geo" +repage "$out" || exit 1; rm -f "$pic"; case $how in copy) wl-copy --type image/png < "$out";; save) mkdir -p "$HOME/Pictures/Screenshots" && cp "$out" "$HOME/Pictures/Screenshots/$name" && wl-copy --type image/png < "$out";; text) t=$(magick "$out" -resize 200% png:- | tesseract stdin stdout --psm 6 2>/dev/null | sed 's/[[:space:]]*$//'); [ -n "$t" ] || { rm -f "$out"; exit 7; }; printf %s "$t" | wl-copy; printf %s "$t" | tr '\\n' ' ';; esac; rm -f "$out"`, "sh", dir, f, geo, then, Qt.formatDateTime(new Date(), "yyyy-MM-dd_HH-mm-ss") + ".png", ...ink2]; work.running = true; }
    Process { id: work; property string said; property string kind; stdout: StdioCollector { id: got } onExited: code => { if (code === 7) Do.say("No text found in that area", true); else if (code) Do.say("That did not work", true); else Do.say(kind === "text" ? `Copied: ${got.text}` : said); } }
    // ---- drawing on the picture: strokes in screen pixels, put into the file by magick before it is cut
    property bool drawing: false
    property string shape: "pen"
    property int ink: 0
    readonly property var inks: ["#ff3344", "#ffffff", "#ffd400", "#33aaff", "#000000"]
    property var strokes: []
    property var stroke: null
    function undo() { strokes = strokes.slice(0, -1); paper.requestPaint(); }
    function marks() { const s = Screen.devicePixelRatio, L = []; for (const k of strokes) { const q = k.p.map(([x, y]) => `${Math.round(x * s)},${Math.round(y * s)}`); L.push("-fill", "none", "-stroke", k.c, "-strokewidth", String(Math.round(4 * s)), "-draw", k.box ? `rectangle ${q[0]} ${q[q.length - 1]}` : `stroke-linecap round stroke-linejoin round polyline ${q.join(" ")}`); } return L; }
    readonly property var acts: mode === "record" ? [["enter", "record this area", () => { const g = `${win.a.w}x${win.a.h}+${win.a.x}+${win.a.y}`; win.stop(); Rec.start(g); }]] : [["enter", "copy", () => win.cut("copy", "Copied the screenshot")], ["s", "save", () => win.cut("save", "Saved to Pictures/Screenshots, and copied")], ["o", "copy the text in it", () => win.cut("text", "")], ["d", win.drawing ? "stop drawing" : "draw", () => { win.drawing = !win.drawing; grid.redraw(); }]].concat(win.drawing ? [["c", "colour", () => { win.ink = (win.ink + 1) % win.inks.length; grid.redraw(); }], ["b", win.shape === "pen" ? "box" : "pen", () => { win.shape = win.shape === "pen" ? "box" : "pen"; grid.redraw(); }], ["u", "undo", () => win.undo()]] : [["r", "record it", () => { const g = `${win.a.w}x${win.a.h}+${win.a.x}+${win.a.y}`; win.stop(); Rec.start(g); }]])
    function press(k) {
        const W = width, H = height; if (k === "Escape") { stop(); return; }
        if (mode === "color") { const d = { h: [-1, 0], Left: [-1, 0], l: [1, 0], Right: [1, 0], k: [0, -1], Up: [0, -1], j: [0, 1], Down: [0, 1], H: [-10, 0], L: [10, 0], K: [0, -10], J: [0, 10] }[k]; if (d) { pick = Qt.point(Math.max(0, Math.min(W - 1, pick.x + d[0])), Math.max(0, Math.min(H - 1, pick.y + d[1]))); grid.redraw(); } else if (k === "Enter") take("hex"); else if (k === "r") take("rgb"); return; }
        const act = acts.find(x => x[0] === (k === "Enter" ? "enter" : k)); if (act) { act[2](); return; } const n = { h: [-10, 0, 0, 0], Left: [-1, 0, 0, 0], l: [10, 0, 0, 0], Right: [1, 0, 0, 0], k: [0, -10, 0, 0], Up: [0, -1, 0, 0], j: [0, 10, 0, 0], Down: [0, 1, 0, 0], H: [0, 0, -10, 0], L: [0, 0, 10, 0], K: [0, 0, 0, -10], J: [0, 0, 0, 10] }[k]; if (n) a = P.nudge(a, n[0], n[1], n[2], n[3], W, H); else if (k === "f") a = { x: 0, y: 0, w: W, h: H }; grid.redraw();
    }
    // ---- colours: read from the frozen picture
    property var now: [0, 0, 0]
    property var near: []
    Canvas {
        id: px; width: 15; height: 11; visible: false; renderTarget: Canvas.Image; onImageLoaded: grid.redraw()
        function read() { const s = Screen.devicePixelRatio, c = getContext("2d"); if (!c || !isImageLoaded(win.pic)) return; c.fillStyle = "#000000"; c.fillRect(0, 0, 15, 11); const sx = Math.round(win.pick.x * s) - 7, sy = Math.round(win.pick.y * s) - 5, W = Math.round(win.width * s), H = Math.round(win.height * s), x0 = Math.max(0, sx), y0 = Math.max(0, sy), x1 = Math.min(W, sx + 15), y1 = Math.min(H, sy + 11); c.drawImage(win.pic, x0, y0, x1 - x0, y1 - y0, x0 - sx, y0 - sy, x1 - x0, y1 - y0); const d = c.getImageData(0, 0, 15, 11).data, L = []; for (let i = 0; i < 165; i++) L.push(P.hex(d[i * 4], d[i * 4 + 1], d[i * 4 + 2])); const m = (5 * 15 + 7) * 4; win.now = [d[m], d[m + 1], d[m + 2]]; win.near = L; }
    }
    function take(how) { const [r, g, b] = now, t = how === "rgb" ? `rgb(${r}, ${g}, ${b})` : P.hex(r, g, b); Conf.colors = [P.hex(r, g, b)].concat(Conf.colors.filter(x => x !== P.hex(r, g, b))).slice(0, 5); stop(); Do.run(["wl-copy", "--", t]); Do.say(`Copied ${t}`); }
    Image { anchors.fill: parent; source: win.pic; cache: false; asynchronous: false; smooth: false }
    Canvas { id: paper; anchors.fill: parent; visible: win.mode === "shot"; onVisibleChanged: requestPaint(); onPaint: { const c = getContext("2d"); c.reset(); c.lineWidth = 4; c.lineCap = c.lineJoin = "round"; for (const k of win.strokes.concat(win.stroke ? [win.stroke] : [])) { const a = k.p[0], z = k.p[k.p.length - 1]; c.strokeStyle = k.c; c.beginPath(); if (k.box) c.rect(Math.min(a[0], z[0]), Math.min(a[1], z[1]), Math.abs(z[0] - a[0]), Math.abs(z[1] - a[1])); else k.p.forEach((q, i) => i ? c.lineTo(q[0], q[1]) : c.moveTo(q[0], q[1])); c.stroke(); } } }
    component Dim: Rectangle { color: "#000000"; opacity: 0.55; visible: win.mode === "shot" || win.mode === "record" }
    Dim { width: parent.width; height: win.a.y } Dim { y: win.a.y; width: win.a.x; height: win.a.h } Dim { x: win.a.x + win.a.w; y: win.a.y; width: parent.width - x; height: win.a.h } Dim { y: win.a.y + win.a.h; width: parent.width; height: parent.height - y }
    Rectangle { visible: win.mode === "shot" || win.mode === "record"; x: win.a.x - 1; y: win.a.y - 1; width: win.a.w + 2; height: win.a.h + 2; color: "transparent"; border.color: K.tone("#ffffff", Conf.theme); border.width: 1 }
    MouseArea {
        anchors.fill: parent; hoverEnabled: win.mode === "color"; cursorShape: Qt.CrossCursor; property point from
        onPressed: m => { from = Qt.point(m.x, m.y); if (win.drawing) win.stroke = { c: win.inks[win.ink], box: win.shape === "box", p: [[m.x, m.y]] }; }
        onReleased: { if (win.stroke && win.stroke.p.length > 1) win.strokes = win.strokes.concat([win.stroke]); win.stroke = null; paper.requestPaint(); }
        onPositionChanged: m => { if (win.mode === "color") { win.pick = Qt.point(Math.floor(m.x), Math.floor(m.y)); grid.redraw(); } else if (win.stroke) { const q = win.stroke.p, l = q[q.length - 1]; if (Math.abs(m.x - l[0]) + Math.abs(m.y - l[1]) > 3) { q.push([m.x, m.y]); paper.requestPaint(); } } else if (pressed && !win.drawing && (Math.abs(m.x - from.x) > 3 || Math.abs(m.y - from.y) > 3)) { win.a = P.area(from.x, from.y, m.x, m.y, win.width, win.height); grid.redraw(); } }
        onClicked: m => { if (win.mode === "color") { win.pick = Qt.point(Math.floor(m.x), Math.floor(m.y)); px.read(); win.take("hex"); } }
    }
    Repeater { model: grid.panes; Rectangle { required property var modelData; x: modelData.x * 8 + 4; y: modelData.y * 20 + 9; width: modelData.w * 8 - 8; height: modelData.h * 20 - 19; color: K.pane(Conf.theme); opacity: 0.9 } }
    Grid {
        id: grid; property var panes: []; property string pk: ""
        anchors.fill: parent; theme: Conf.theme; focus: true; through: win.mode !== ""
        Keys.onPressed: e => { const N = { [Qt.Key_Escape]: "Escape", [Qt.Key_Return]: "Enter", [Qt.Key_Enter]: "Enter", [Qt.Key_Up]: "Up", [Qt.Key_Down]: "Down", [Qt.Key_Left]: "Left", [Qt.Key_Right]: "Right" }; win.press(N[e.key] || e.text); e.accepted = true; }
        paint: b => {
            const C = K.C;
            if (win.mode === "color") {
                px.read(); const w = 66, h = 17, right = win.pick.x < win.width / 2, x = right ? b.w - w - 3 : 2, y = win.pick.y < win.height / 2 ? b.h - h - 3 : 2, [r, g, l] = win.now, hx = P.hex(r, g, l); b.pop(x, y, w, h, "color");
                win.near.forEach((p, i) => b.put(x + 3 + (i % 15) * 2, y + 2 + Math.floor(i / 15), "  ", C.val, p)); b.put(x + 17, y + 7, "[]", r + g + l > 380 ? "#000001" : "#fffffe", hx, 1);
                b.fill(x + 37, y + 2, 25, 3, hx); [["hex", hx], ["rgb", `${r}, ${g}, ${l}`], ["hsl", P.hsl(r, g, l)]].forEach(([k, v], i) => { b.put(x + 37, y + 6 + i, k, C.dim); b.put(x + 42, y + 6 + i, v, i ? C.val : C.lab, "", !i); }); if (Conf.colors.length) b.put(x + 37, y + 10, "picked before", C.dim); Conf.colors.forEach((p, i) => b.fill(x + 37 + i * 5, y + 11, 4, 2, p));
                b.hints(x + 3, y + h - 2, [["click", "copy hex"], ["h j k l", "move"], ["r", "copy rgb"], ["esc", "close"]]);
            } else if (win.mode) {
                const A = win.a, n = win.acts.reduce((s, [k, d]) => s + k.length + d.length + 4, 0) + 2, cx = Math.max(0, Math.min(b.w - n - 1, Math.floor(A.x / 8))), low = Math.ceil((A.y + A.h) / 20), y = low + 3 <= b.h ? low : A.y >= 80 ? Math.floor(A.y / 20) - 4 : b.h - 4, t = ` ${A.w} x ${A.h} `; b.pop(cx, y, n, 3, ""); let x = cx + 2;
                for (const [k, d, fn] of win.acts) { const x0 = x; x = b.put(x, y + 1, k + " ", C.lab, "", 1); x = b.put(x, y + 1, d, C.val); b.click(x0, y, x - x0, 3, fn); x += 3; } const ty = A.y >= 20 ? Math.floor(A.y / 20) - 1 : 0; b.put(Math.min(b.w - t.length, Math.floor(A.x / 8)), ty, t, C.ink, C.lab, 1);
            }
            const k = JSON.stringify(b.panes); if (k !== pk) { pk = k; panes = b.panes; }
        }
    }
}
