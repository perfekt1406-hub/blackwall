import QtQuick
import "../core"
import "../engine/Cells.js" as K
Pop {
    property bool region: false
    watch: [Rec.sound, Rec.mic, Rec.pointer, region].join()
    readonly property var rows: [["record", region ? "an area" : "whole screen", () => region = !region], ["sound", Rec.sound, () => Rec.sound = !Rec.sound], ["microphone", Rec.mic, () => Rec.mic = !Rec.mic], ["show the pointer", Rec.pointer, () => Rec.pointer = !Rec.pointer]]
    function draw(b) {
        const w = 50, h = 9, x = Math.floor((b.w - w) / 2), y = Math.floor((b.h - h) / 2); b.pop(x, y, w, h, "record");
        rows.forEach(([n, v, fn], i) => { const yy = y + 2 + i, on = i === sel, bg = on ? c.hover : ""; if (on) b.fill(x + 1, yy, w - 2, 1, bg); b.put(x + 3, yy, n, on ? c.lab : c.val, bg, on); if (typeof v === "boolean") b.put(x + w - 7, yy, v ? " on " : " off", v ? c.ink : c.dim, v ? c.lab : bg, v); else { const s = `< ${v} >`; b.put(x + w - 3 - s.length, yy, s, c.val, bg); } b.click(x + 1, yy, w - 2, 1, () => { sel = i; fn(); }); });
        b.hints(x + 3, y + h - 2, [["enter", "start"], ["h l", "change"], ["esc", "close"]]);
    }
    function key(k) { if (move(k, rows.length)) return true; if (["h", "l", "Left", "Right", " "].includes(k)) rows[sel][2](); else if (k === "Enter") { close(); if (region) host.wantShot("record"); else Rec.start(host.screen.name); } else return false; return true; }
}
