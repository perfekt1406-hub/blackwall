import QtQuick
import Qt.labs.folderlistmodel
import Quickshell
import "../core"
import "../engine/Cells.js" as K
Pop {
    id: p
    readonly property string dir: Conf.walls || (Quickshell.env("HOME") || "") + "/Pictures/Wallpapers"
    readonly property int cols: 4
    readonly property int rowsN: 2
    FolderListModel { id: files; folder: p.active ? "file://" + p.dir : ""; showDirs: false; nameFilters: ["*.jpg", "*.jpeg", "*.png", "*.webp", "*.JPG", "*.PNG"]; sortField: FolderListModel.Name; onCountChanged: p.find() }
    function find() { if (!active) return; for (let i = 0; i < files.count; i++) if (files.get(i, "filePath") === Conf.wall) sel = i; host.redraw(); }
    function open() { find(); }
    function use(i) { const f = files.get(i, "filePath"); if (!f) return; Conf.wall = f; Do.run(["sh", "-c", "s=$HOME/.config/quickshell/hyprquickpaper/commands.sh; if [ -x \"$s\" ] || [ -r \"$s\" ]; then exec bash \"$s\" \"$1\"; else exec awww img \"$1\" -t outer --transition-duration 1; fi", "sh", f]); }
    function draw(b) {
        const n = files.count, tw = Math.min(40, Math.floor((b.w - 14) / cols) - 2), th = Math.max(4, Math.floor(tw * 8 / 1.6 / 20)), w = cols * (tw + 2) + 4, h = rowsN * (th + 3) + 5, x = Math.floor((b.w - w) / 2), y = Math.max(1, Math.floor((b.h - h) / 2)), per = cols * rowsN; sel = Math.max(0, Math.min(sel, n - 1)); const top = Math.floor(sel / per) * per;
        b.pop(x, y, w, h, "wallpapers", n ? `${sel + 1} of ${n}` : ""); if (!n) { b.put(x + 3, y + 2, "No pictures in", c.dim); b.put(x + 3, y + 3, K.fit(dir, w - 6), c.val); }
        for (let i = top; i < Math.min(n, top + per); i++) { const k = i - top, on = i === sel, tx = x + 3 + (k % cols) * (tw + 2), ty = y + 2 + Math.floor(k / cols) * (th + 3), f = files.get(i, "filePath"); b.panes.push({ x: tx, y: ty, w: tw, h: th, img: f, dim: !on }); if (on) { b.put(tx, ty, "┏━━", c.lab, "", 1); b.put(tx + tw - 3, ty, "━━┓", c.lab, "", 1); b.put(tx, ty + th - 1, "┗━━", c.lab, "", 1); b.put(tx + tw - 3, ty + th - 1, "━━┛", c.lab, "", 1); } b.put(tx, ty + th, " " + K.fit(K.title(f.split("/").pop().replace(/\.[^.]+$/, "")), tw - 2) + " ", on ? c.ink : c.dim, on ? c.lab : "", on); b.click(tx, ty, tw, th + 1, () => { sel = i; use(i); }); }
        b.hints(x + 3, y + h - 2, [["h j k l", "choose"], ["enter", "use it"], ["esc", "close"]]);
    }
    function key(k) { const n = files.count, d = { h: -1, Left: -1, l: 1, Right: 1, j: cols, Down: cols, k: -cols, Up: -cols }[k]; if (d && n) sel = Math.max(0, Math.min(n - 1, sel + d)); else if (k === "Enter" && n) use(sel); else return !!d; return true; }
}
