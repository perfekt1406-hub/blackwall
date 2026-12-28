// The glass everything stands on: dark, with scanlines; the blur behind it is the compositor's
import QtQuick
import "Cells.js" as K
import "../core"
Item {
    id: g
    property real dark: Conf.dark
    Rectangle { anchors.fill: parent; color: K.pane(Conf.theme); opacity: g.dark }
    Image { anchors.fill: parent; visible: Conf.fx; source: "scan.png"; fillMode: Image.Tile; smooth: false; horizontalAlignment: Image.AlignLeft; verticalAlignment: Image.AlignTop }
}
