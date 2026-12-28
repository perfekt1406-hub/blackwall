import QtQuick
import Quickshell.Services.UPower
import "../core"
import "../core/Parse.js" as P
Pop {
    watch: [Sys.batPct, Sys.batLeft, Sys.plugged, Sys.bright, Sys.hasBat ? Sys.bat.changeRate.toFixed(1) : ""].join("|")
    function rows() {
        const L = [], u = Sys.bat; if (!Sys.hasBat) L.push({ n: "No battery found", dim: true }); else {
            L.push({ n: "charge", v: Sys.batPct + "%" });
            if (Sys.plugged) L.push({ n: "charger", v: u.timeToFull >= 60 ? "full in " + P.span(u.timeToFull) : "connected" }); else L.push({ n: `until it shuts down at ${Conf.stopAt}%`, v: Sys.batPct <= Conf.stopAt ? "now" : Sys.batLeft ? "about " + P.span(Sys.batLeft) : "measuring" });
            if (u.changeRate >= 0.1) L.push({ n: Sys.plugged ? "charging with" : "using", v: u.changeRate.toFixed(1) + " W" });
            if (u.healthSupported && u.healthPercentage > 0) L.push({ n: "health", v: Math.round(u.healthPercentage) + "%" });
        }
        if (Sys.bright >= 0) L.push({ n: "screen brightness", v: Sys.bright, set: v => Sys.setBright(v) }); L.push({ n: "what uses the most", v: "", do: () => host.show("top") }); return L;
    }
    function draw(b) { menu(b, "battery", "battery", rows(), undefined, 58); }
    function key(k) { return menuKey(k, rows()); }
}
