import QtQuick
import Quickshell
import Quickshell.Services.SystemTray
import "../core"
import "../engine/Cells.js" as K
Pop {
    id: p
    property var inside: null           // the item whose own menu is open
    readonly property var items: SystemTray.items.values
    readonly property var entries: opener.children ? opener.children.values.filter(e => !e.isSeparator && e.text) : []
    watch: items.map(i => i.id + i.title + i.status).join() + "|" + entries.map(e => e.text + e.enabled + e.checkState).join()
    QsMenuOpener { id: opener; menu: p.inside ? p.inside.menu : null }
    function open() { inside = null; }
    function closed() { inside = null; }
    function label(i) { return K.title(i.title || i.tooltipTitle || i.id || "?"); }
    function rows() {
        if (inside) return [{ n: "back", v: "", do: () => { inside = null; sel = 0; } }].concat(entries.map(e => ({ n: K.clean(e.text).replace(/_(.)/, "$1"), dim: !e.enabled, v: e.checkState === Qt.Checked ? "on" : e.hasChildren ? "more" : "", do: e.enabled && !e.hasChildren ? () => { e.triggered(); close(); } : null })));
        if (!items.length) return [{ n: "Nothing in the tray", dim: true }];
        return items.map(i => ({ n: label(i), v: i.status === Status.NeedsAttention ? "wants attention" : "", do: () => { if (i.onlyMenu && i.hasMenu) { inside = i; sel = 0; } else { i.activate(); close(); } } }));
    }
    function draw(b) { menu(b, "tray", inside ? label(inside) : "tray", rows(), inside ? [["enter", "choose"], ["esc", "close"]] : [["enter", "open"], ["m", "its menu"], ["tab", "next menu"]], 50); }
    function key(k) { if (k === "m" && !inside && items[sel] && items[sel].hasMenu) { inside = items[sel]; sel = 0; return true; } if (k === "Backspace" && inside) { inside = null; sel = 0; return true; } return menuKey(k, rows()); }
}
