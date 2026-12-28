pragma Singleton
// Weather from open-meteo.com, the same source as before. Place: the city in the settings, or where the internet address says.
import QtQuick
import Quickshell
import Quickshell.Io
import "Parse.js" as P

Singleton {
    id: s
    property var w: null                // what Parse.weather makes of the answer
    property string place: ""
    property bool failed: false
    property real got: 0
    property string where: ""
    readonly property string sample: Quickshell.env("TUI_WEATHER") || ""      // tests: a file instead of the internet
    function look() { if (sample) { get.command = ["cat", sample]; place = "sample city"; get.running = true; return; } if (Do.test) return; if (where) return ask(); find.command = Conf.city ? ["curl", "-sfG", "-m", "10", "https://geocoding-api.open-meteo.com/v1/search", "-d", "count=1", "--data-urlencode", "name=" + Conf.city] : ["curl", "-sf", "-m", "10", "http://ip-api.com/json/?fields=status,city,lat,lon"]; find.running = true; }
    function ask() { get.command = ["curl", "-sf", "--compressed", "-m", "30", "https://api.open-meteo.com/v1/forecast?" + where + "&current=temperature_2m,apparent_temperature,weather_code,wind_speed_10m,wind_direction_10m,relative_humidity_2m&hourly=temperature_2m,precipitation_probability,relative_humidity_2m,precipitation&daily=weather_code,temperature_2m_max,temperature_2m_min,sunrise,sunset,wind_speed_10m_max,wind_direction_10m_dominant,precipitation_sum&timezone=auto&past_days=14&forecast_days=16"]; get.running = true; }
    Process { id: find; stdout: StdioCollector { onStreamFinished: { try { const j = JSON.parse(text), r = j.results ? j.results[0] : j, la = r.lat ?? r.latitude, lo = r.lon ?? r.longitude; if (typeof la !== "number" || typeof lo !== "number") throw 0; s.where = `latitude=${la.toFixed(2)}&longitude=${lo.toFixed(2)}`; s.place = r.name || r.city || ""; s.ask(); } catch (e) { s.failed = true; } } } }
    Process { id: get; stdout: StdioCollector { onStreamFinished: { const r = P.weather(text); s.failed = !r; if (r) { s.w = r; s.got = Date.now(); if (!s.sample) kept.setText(JSON.stringify({ at: s.got, place: s.place, text: text })); } } } }
    // the last answer, so a restart shows it at once: from today and at most 6 hours old
    FileView { id: kept; path: Quickshell.stateDir + "/weather.json"; blockLoading: true; printErrors: false }
    Component.onCompleted: { if (sample || Do.test) return; try { const k = JSON.parse(kept.text()), d = f => Qt.formatDate(f, "yyyyMMdd"); if (Date.now() - k.at < 6 * 3600000 && d(new Date(k.at)) === d(new Date())) { const r = P.weather(k.text); if (r && !w) { w = r; place = k.place; } } } catch (e) {} }
    Connections { target: Conf; function onCityChanged() { s.where = ""; s.look(); } }
    Timer { interval: s.failed ? 30000 : 1800000; running: true; repeat: true; triggeredOnStart: true; onTriggered: { if (!Conf.city && Date.now() - s.got > 6 * 3600000) s.where = ""; s.look(); } }
}
