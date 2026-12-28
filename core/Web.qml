pragma Singleton
// Is there internet behind the Wi-Fi, and how much was used today. One tiny request a minute; no request while there is no network.
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Networking
import "Parse.js" as P

Singleton {
    id: s
    property int misses: 0
    property bool asked: false
    readonly property bool linked: { for (const d of Networking.devices.values) if (d.connected) return true; return false; }
    readonly property bool dead: linked && misses >= 2        // one lost answer is not an outage
    readonly property bool known: asked
    property alias today: store.today
    readonly property real usedToday: store.today && store.today.sum || 0
    function look() { if (!linked || Do.test) return; ask.running = true; }
    onLinkedChanged: { misses = 0; if (linked) soon.restart(); }
    Timer { id: soon; interval: 4000; onTriggered: s.look() }
    Timer { interval: s.misses ? 15000 : 60000; running: true; repeat: true; triggeredOnStart: true; onTriggered: s.look() }
    // a sign-in page answers with something else than an empty 204
    Process { id: ask; command: ["sh", "-c", "for u in http://cp.cloudflare.com/generate_204 http://connectivitycheck.gstatic.com/generate_204; do [ \"$(curl -s -m 6 -o /dev/null -w '%{http_code}' $u)\" = 204 ] && exit 0; done; exit 1"]; onExited: code => { s.asked = true; s.misses = code ? s.misses + 1 : 0; } }
    function count(net) { const o = store.today && store.today.day ? store.today : null, n = P.traffic(net, o && o.cards, Conf.netOver); store.today = Object.assign(P.used(o && { day: o.day, sum: o.sum, last: 0 }, n.down + n.up, Qt.formatDate(new Date(), "yyyy-MM-dd")), { cards: n.cards }); }
    FileView { id: file; path: Quickshell.stateDir + "/used-today.json"; blockLoading: true; printErrors: false; JsonAdapter { id: store; property var today: ({}) } }
    Timer { interval: 30000; running: true; repeat: true; onTriggered: file.writeAdapter() }
    Component.onDestruction: file.writeAdapter()
}
