//@ pragma UseQApplication
//@ pragma StateDir $BASE/tui-desktop
import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import "bars"
import "pops"
import "core"
import "lock"

ShellRoot {
    id: root
    readonly property var here: { const m = Hyprland.focusedMonitor; return Quickshell.screens.find(s => m && s.name === m.name) || Quickshell.screens[0]; }
    property var bottom: null
    Variants {
        model: Quickshell.screens
        Scope {
            id: sc
            required property var modelData
            TopLine { screen: sc.modelData; onOpen: w => root.toggle(w) }
            BottomLine { id: bl; screen: sc.modelData; opened: layer.mode; onOpen: w => root.toggle(w); Component.onCompleted: root.bottom = bl }
        }
    }
    function toggle(w) { if (lock.locked) return false; if (root.bottom) layer.at = root.bottom.at; if (layer.mode === "") layer.screen = root.here; return layer.toggle(w); }
    Layer { id: layer; onWantLock: lock.start(); onWantShot: how => root.shoot(how) }
    Shot { id: shot }
    function shoot(how) { if (lock.locked) return; layer.close(); osd.shown = false; shot.screen = root.here; shot.start(how); }
    Lock { id: lock }
    Connections { target: lock; function onLockedChanged() { if (lock.locked) layer.close(); } }
    Toasts { id: toasts; screen: root.here }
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
        function ctrl(k: string): void { layer.ctrl(k); }
        function toastText(): string { return toasts.text(); }
        function toastClick(x: int, y: int, right: bool): string { return String(toasts.clickAt(x, y, right ? Qt.RightButton : Qt.LeftButton)); }
        function locked(): string { return `${lock.locked} ${lock.secure} ${lock.told}`; }
        function lockKey(k: string): void { lock.press(k); }
        function shotKey(k: string): void { shot.press(k); }
        function shotNow(): string { return `${shot.mode} ${shot.visible} ${shot.geo} ${shot.now.join(",")} ${shot.pick.x},${shot.pick.y}`; }
        function due(): void { Plans.check(); }
        function log(): string { const t = Do.log.join("\n"); Do.log = []; return t; }
    } }
}
