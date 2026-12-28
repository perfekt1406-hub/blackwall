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
    function ask() { get.command = ["curl", "-sf", "-m", "15", "https://api.open-meteo.com/v1/forecast?" + where + "&current=temperature_2m,apparent_temperature,weather_code,wind_speed_10m,wind_direction_10m,relative_humidity_2m&hourly=temperature_2m,precipitation_probability&daily=weather_code,temperature_2m_max,temperature_2m_min,sunrise,sunset&timezone=auto&forecast_days=7"]; get.running = true; }
    Process { id: find; stdout: StdioCollector { onStreamFinished: { try { const j = JSON.parse(text), r = j.results ? j.results[0] : j, la = r.lat ?? r.latitude, lo = r.lon ?? r.longitude; if (typeof la !== "number" || typeof lo !== "number") throw 0; s.where = `latitude=${la.toFixed(2)}&longitude=${lo.toFixed(2)}`; s.place = r.name || r.city || ""; s.ask(); } catch (e) { s.failed = true; } } } }
    Process { id: get; stdout: StdioCollector { onStreamFinished: { const r = P.weather(text); s.failed = !r; if (r) { s.w = r; s.got = Date.now(); } } } }
    Connections { target: Conf; function onCityChanged() { s.where = ""; s.look(); } }
    Timer { interval: s.failed ? 120000 : 1800000; running: true; repeat: true; triggeredOnStart: true; onTriggered: { if (!Conf.city && Date.now() - s.got > 6 * 3600000) s.where = ""; s.look(); } }
}
