pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    property alias theme: a.theme
    property alias dark: a.dark
    property alias city: a.city
    property alias wall: a.wall
    property alias walls: a.walls
    property alias colors: a.colors
    property alias limit: a.limit
    property alias fx: a.fx
    readonly property int stopAt: 3     // battery %: the host shuts the system down here (power-watch.sh STOP)
    readonly property string netCard: "wlan0"   // wlower carries the same bytes again
    FileView {
        path: Quickshell.stateDir + "/settings.json"; watchChanges: true; printErrors: false; blockLoading: true
        onFileChanged: reload(); onAdapterUpdated: writeAdapter()
        JsonAdapter { id: a; property string theme: "mono"; property real dark: 0.68; property string city: ""; property string wall: ""; property string walls: ""; property var colors: []; property real limit: 0; property bool fx: true }
    }
}
