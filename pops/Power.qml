import QtQuick
import "../core"
Pop {
    readonly property var list: [["lock", "", null], ["sleep", "", ["systemctl", "suspend"]], ["restart", "Restarting", ["systemctl", "reboot"]], ["shut down", "Shutting down", ["systemctl", "poweroff"]]]
    function go(i) { const [n, sure, cmd] = list[i]; if (!cmd) { close(); host.wantLock(); return; } if (sure) { sel = i; twice(n, () => { close(); Do.run(cmd); }); } else { close(); Do.run(cmd); } }
    function open() { asked = ""; }
    function draw(b) {
        const w = 34, h = list.length + 2, x = Math.floor((b.w - w) / 2), y = Math.floor((b.h - h) / 2); b.pop(x, y, w, h, "power");
        list.forEach((l, i) => { const on = i === sel, yy = y + 1 + i; if (on) b.fill(x + 1, yy, w - 2, 1, c.lab); b.put(x + 3, yy, l[0] + (asked === l[0] ? ": enter again" : ""), on ? c.ink : c.val, on ? c.lab : "", on); b.click(x + 1, yy, w - 2, 1, () => { sel = i; go(i); }); });
    }
    function key(k) { if (move(k, list.length)) return true; if (k === "Enter") go(sel); else return false; return true; }
}
