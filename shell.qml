//@ pragma UseQApplication
//@ pragma StateDir $BASE/blackwall
import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import "bars"
import "pops"
import "core"
import "engine/Cells.js" as K
import "lock"
import "desk"

ShellRoot {
    id: root
    readonly property var here: { const m = Hyprland.focusedMonitor; return Quickshell.screens.find(s => m && s.name === m.name) || Quickshell.screens[0]; }
    property var bottom: null
    property var frames: null
    // kitty takes the theme's colours too (the file is there only while bin/blackwall has the look on)
    function dye() { Do.run(["sh", "-c", "f=$XDG_RUNTIME_DIR/blackwall-kitty.conf; [ -e \"$f\" ] || exit 0; sed -i \"s/^foreground .*/foreground $1/; s/^background #.*/background $2/; s/^cursor #.*/cursor $3/\" \"$f\"; pkill -USR1 -u \"$(id -u)\" -x kitty", "sh", K.tone("#d2d2d2", Conf.theme), K.pane(Conf.theme), K.tone("#ffffff", Conf.theme)]); }
    Connections { target: Conf; function onThemeChanged() { root.dye(); } }
    Component.onCompleted: if (Conf.theme !== "mono") dye()
    Variants {
        model: Quickshell.screens
        Scope {
            id: sc
            required property var modelData
            Frames { id: fr; screen: sc.modelData; hold: lock.locked; aside: side.shown && side.screen === sc.modelData ? side.width : 0; Component.onCompleted: root.frames = fr } Desks { screen: sc.modelData } Floats { screen: sc.modelData } TopLine { screen: sc.modelData; onOpen: w => root.toggle(w) }
            BottomLine { id: bl; screen: sc.modelData; opened: layer.mode; typed: layer.typed; onOpen: w => root.toggle(w); Component.onCompleted: root.bottom = bl }
        }
    }
    function toggle(w) { if (w === "theme") { const T = ["mono", "red", "blue", "purple"]; Conf.theme = T[(Math.max(0, T.indexOf(Conf.theme)) + 1) % 4]; return true; } if (w === "side") { side.shown = !side.shown; return true; } if (lock.locked) return false; if (root.bottom) layer.at = root.bottom.at; if (layer.mode === "") layer.screen = root.here; return layer.toggle(w); }
    Layer { id: layer; onWantLock: lock.start(); onWantShot: how => root.shoot(how) }
    Shot { id: shot }
    function shoot(how) { if (lock.locked) return; layer.close(); osd.shown = false; shot.screen = root.here; shot.start(how); }
    Lock { id: lock }
    Connections { target: lock; function onLockedChanged() { if (lock.locked) layer.close(); } }
    readonly property var live: Live      // night light, pointer, see-through apps: must exist from the start
    Side { id: side; screen: root.here; onOpen: w => root.toggle(w) }
    Toasts { id: toasts; screen: root.here; aside: side.shown ? 48 * 8 : 0 }
    Osd { id: osd; screen: root.here; hush: layer.mode === "sound" || layer.mode === "battery" }
    Timer { id: shotSaid; interval: 700; onTriggered: Do.say("Saved to Pictures/Screenshots, and copied") }
    IpcHandler {
        target: "tui"
        function toggle(what: string): string { return root.toggle(what) ? "ok" : `no such pop-up: ${what}`; }
        function shot(): void { root.shoot("shot"); }
        function screen(): void { osd.shown = false; Do.run(["sh", "-c", "d=$HOME/Pictures/Screenshots; mkdir -p \"$d\"; f=$d/$(date +%F_%H-%M-%S).png; grim -o \"$1\" \"$f\" && wl-copy --type image/png < \"$f\"", "sh", root.here.name]); shotSaid.restart(); }
        function nextTheme(): void { const T = ["mono", "red", "blue", "purple"]; Conf.theme = T[(Math.max(0, T.indexOf(Conf.theme)) + 1) % 4]; }
        function color(): void { root.shoot("color"); }
        function record(): void { if (Rec.on) Rec.stop(); else root.toggle("record"); }
        function lock(): void { lock.start(); }
        function job(cmd: string): void { Jobs.run(cmd); }
        function close(): void { layer.close(); }
        function volume(steps: int): void { Snd.step(steps); }
        function mute(): void { Snd.toggleMute(); }
        function mic(): void { Snd.toggleMic(); }
        function brightness(steps: int): void { Sys.setBright(Math.round(Sys.bright / 5 + steps) * 5); }
        function theme(name: string): void { Conf.theme = name; }
    }
    // only for tests: press keys, read the screen
    LazyLoader { active: Do.test; IpcHandler {
        target: "test"
        function key(k: string): void { layer.press(k); }
        function type(s: string): void { for (const c of s) layer.press(c); }
        function text(): string { return layer.text(); }
        function mode(): string { return layer.mode; }
        function click(x: int, y: int): string { return String(layer.clickAt(x, y)); }
        function wheel(x: int, y: int, n: int): string { return String(layer.wheelAt(x, y, n)); }
        function ctrl(k: string): void { layer.ctrl(k); }
        function toastText(): string { return toasts.text(); }
        function toastClick(x: int, y: int, right: bool): string { return String(toasts.clickAt(x, y, right ? Qt.RightButton : Qt.LeftButton)); }
        function locked(): string { return `${lock.locked} ${lock.secure} ${lock.told}`; }
        function lockKey(k: string): void { lock.press(k); }
        function shotKey(k: string): void { shot.press(k); }
        function shotNow(): string { return `${shot.mode} ${shot.visible} ${shot.geo} ${shot.now.join(",")} ${shot.pick.x},${shot.pick.y}`; }
        function sideText(): string { return side.shown ? side.text() : ""; }
        function due(): void { Plans.check(); }
        function clock(): string { return root.frames.where(); }
        function gpu(): string { return `${Math.round(Sys.gpu)} ${Sys.nv >= 0 ? "nvidia " + Math.round(Sys.nvTmp) : "other"}`; }
        function fill(): void { let a = 30, b = 12, m = 48, t = 52, d = 0, u = 0; const r = n => (Math.random() - .5) * n, lim = (v, lo, hi) => Math.max(lo, Math.min(hi, v)), H = Sys.hist; for (const k in H) H[k].length = 0; for (let i = 0; i < 600; i++) { a = lim(a + r(16) + (28 - a) * .08, 3, 96); b = lim(b + r(12) + (18 - b) * .06, 0, 90); m = lim(m + r(1.2), 40, 66); t = lim(t + r(3) + (54 - t) * .05, 44, 72); d = i % 90 < 34 ? lim(d + r(9e5) + 1.2e5, 2e4, 6e6) : lim(d * .7, 4e3, 6e6); u = lim(u * .8 + Math.random() * 9e4, 1e3, 1e6); H.cpu.push(a); H.gpu.push(b); H.mem.push(m); H.tmp.push(t); H.down.push(d); H.up.push(u); } const S = Sys.slow; S.cpu.length = S.gpu.length = 0; for (let i = 0; i < 600; i++) { const on = i > 458; S.gpu.push(on ? (i % 23 === 0 ? 34 : lim(95 + r(5), 88, 99)) : lim(6 + r(9), 0, 22)); S.cpu.push(lim((on ? 41 : 16) + r(on ? 16 : 14), 3, 90)); } Jobs.started = [{ id: "tui-job-x", cmd: "python train.py --size small", at: Date.now() - 47 * 6e4, line: "epoch 14 of 40, loss 0.218, 1.9 s per step", off: false }]; Sys.tick(); }
        function heat(): string { Sys.hot = true; Sys.tick(); return String(Math.round(Sys.tmp)); }
        function log(): string { const t = Do.log.join("\n"); Do.log = []; return t; }
    } }
}
