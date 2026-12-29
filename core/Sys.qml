pragma Singleton
// Live readings, taken once for everything that shows them. No programs are started for this except one look for the
// sensors and, while there is an NVIDIA card, one nvidia-smi that keeps running.
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.UPower
import "Parse.js" as P

Singleton {
    id: s
    property real cpu: 0
    property real gpu: -1               // the NVIDIA card if there is one, else the graphics that have a file for it
    property string cpuName: ""         // as short as people say it
    property string gpuName: ""
    property real nv: -1
    property real nvTmp: -1             // its temperature
    property real nvW: -1               // watts
    property real nvUsed: -1            // its memory in GB, and how much there is
    property real nvAll: -1
    property real tmp: -1
    property real memPct: 0
    property real memUsed: 0
    property var ram: ({})              // GB: all, used by programs, cache, free, swap and how much of it
    property real down: 0
    property real up: 0
    property bool hot: false            // the top bar marks it: on above 70, off below 64, so it does not flicker
    property var hist: ({ cpu: [], gpu: [], mem: [], tmp: [], down: [], up: [] })
    property bool wide: false           // the CPU window is in view: look at every core
    property var cores: []
    property var lastCores: null
    property int bright: -1
    property int brightMax: 0
    signal brightSet()
    function setBright(v) { if (brightMax < 1) return; bright = Math.max(5, Math.min(100, Math.round(v))); held = Date.now(); Do.run(["brightnessctl", "-q", "set", bright + "%"]); brightSet(); }
    property real held: 0               // just set here: do not read the old value back over it
    signal tick()
    property var lastCpu: null
    property var lastNet: null
    property real lastAt: 0
    readonly property var bat: UPower.displayDevice
    readonly property bool hasBat: !!bat && bat.ready && bat.isLaptopBattery
    readonly property int batPct: hasBat ? Math.round(bat.percentage * 100) : -1
    property real watts: 0              // what the battery gives; the host writes it, the battery in here is a stand-in
    readonly property bool plugged: !UPower.onBattery
    property var drops: []
    property int batLeft: 0             // seconds until the clean shutdown; 0 = not known yet
    function drain() { if (!hasBat || plugged) { drops = []; batLeft = 0; return; } const d = drops; if (!d.length || batPct < d[d.length - 1][1]) d.push([Date.now(), batPct]); else if (batPct > d[d.length - 1][1]) d.length = 0; batLeft = P.leftByDrops(d, Conf.stopAt, Date.now()); }
    property var slow: ({ cpu: [], gpu: [] })          // the same as averages of 20 seconds, for the last 3 hours
    property var part: ({ cpu: [], gpu: [] })
    function keep(k, v) { const a = hist[k]; a.push(v); if (a.length > 600) a.shift(); const q = part[k]; if (!q) return; q.push(v); if (q.length < 10) return; slow[k].push(q.reduce((x, y) => x + y, 0) / q.length); q.length = 0; if (slow[k].length > 600) slow[k].shift(); }
    function read(f) { if (!f.path) return ""; f.reload(); return f.text() || ""; }
    // every core: against the last time anyone looked, so the first picture is an average and not empty
    function each(st) { const n = P.cores(st); cores = P.coreLoad(lastCores || n.map(() => [0, 0]), n); lastCores = n; }
    onWideChanged: if (wide) each(read(fStat))
    function sample() {
        const st = read(fStat); if (wide) each(st);
        const c = P.cpuTimes(st), l = P.cpuLoad(lastCpu, c); if (l !== null) { cpu = l; keep("cpu", l); } lastCpu = c;
        const m = P.memory(read(fMem)); memPct = m.pct; memUsed = m.used; ram = P.ram(fMem.text() || ""); keep("mem", m.pct);
        const d = read(fNet), n = P.traffic(d, lastNet, Conf.netOver), t = Date.now(); if (lastNet && t > lastAt) { down = n.down * 1000 / (t - lastAt); up = n.up * 1000 / (t - lastAt); keep("down", down); keep("up", up); } lastNet = n.cards; lastAt = t; if (d) Web.count(d);
        const g = nv >= 0 ? nv : parseInt(read(fGpu)); if (!isNaN(g)) { gpu = g; keep("gpu", g); }
        const h = parseInt(read(fTmp)); if (!isNaN(h)) { tmp = h / 1000; keep("tmp", tmp); hot = tmp > (hot ? 64 : 70); }
        watts = plugged ? 0 : parseFloat(read(fWat)) || 0; drain();
        if (brightMax > 0 && Date.now() - held > 1500) { const v = parseInt(read(fBri)); if (!isNaN(v)) bright = Math.round(v / brightMax * 100); }
        tick();
    }
    FileView { id: fStat; path: "/proc/stat"; blockLoading: true; printErrors: false }
    FileView { path: "/proc/cpuinfo"; printErrors: false; onLoaded: s.cpuName = (/model name\s*: (.*)/.exec(text()) || ["", ""])[1].replace(/\((R|TM)\)|CPU|Processor|w\/.*|with .*|@.*/g, "").replace(/\s+/g, " ").trim() }
    FileView { id: fMem; path: "/proc/meminfo"; blockLoading: true; printErrors: false }
    FileView { id: fNet; path: "/proc/net/dev"; blockLoading: true; printErrors: false }
    FileView { id: fBri; blockLoading: true; printErrors: false }
    FileView { id: fGpu; blockLoading: true; printErrors: false }
    FileView { id: fWat; path: "/run/battery-watts"; blockLoading: true; printErrors: false }
    FileView { id: fTmp; blockLoading: true; printErrors: false }
    Process {
        running: true
        command: ["sh", "-c", "for b in /sys/class/backlight/*; do [ -r $b/brightness ] && echo bri $b/brightness $(cat $b/max_brightness) && break; done; for f in /sys/class/drm/card*/device/gpu_busy_percent; do [ -r $f ] && echo gpu $f && break; done; for n in k10temp coretemp amdgpu; do for h in /sys/class/hwmon/*; do [ \"$(cat $h/name)\" = $n ] && [ -r $h/temp1_input ] && echo tmp $h/temp1_input && exit; done; done"]
        stdout: StdioCollector { onStreamFinished: { for (const l of text.split("\n")) { const p = l.split(" "); if (p[0] === "gpu") fGpu.path = p[1]; if (p[0] === "bri") { fBri.path = p[1]; brightMax = parseInt(p[2]) || 0; } if (p[0] === "tmp") fTmp.path = p[1]; } } }
    }
    // the driver has no file for the load. The card can come and go while the shell runs, so look again now and then
    onNvChanged: if ((nv >= 0) !== nvWas) { nvWas = nv >= 0; hist.gpu.length = 0; }
    property bool nvWas: false
    Process {
        id: smi; running: true
        command: ["sh", "-c", "ls /proc/driver/nvidia/gpus/* >/dev/null 2>&1 && exec nvidia-smi --query-gpu=utilization.gpu,temperature.gpu,power.draw,memory.used,memory.total,name --format=csv,noheader,nounits -l 2 2>/dev/null"]
        stdout: SplitParser { onRead: l => { const p = l.split(",").map(x => { const v = parseFloat(x); return isNaN(v) ? -1 : v; }); s.nv = p[0]; s.nvTmp = p[1] ?? -1; s.nvW = p[2] ?? -1; s.nvUsed = p[3] >= 0 ? p[3] / 1024 : -1; s.nvAll = p[4] > 0 ? p[4] / 1024 : -1; s.gpuName = (l.split(",")[5] || "").replace(/NVIDIA|GeForce|GPU/g, "").replace(/\s+/g, " ").trim(); } }
        onExited: { s.nv = s.nvTmp = s.nvW = s.nvUsed = s.nvAll = -1; }
    }
    Timer { interval: 15000; running: !smi.running; repeat: true; onTriggered: smi.running = true }
    Timer { interval: 2000; running: true; repeat: true; triggeredOnStart: true; onTriggered: s.sample() }
}
