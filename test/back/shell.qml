// the test screen's wallpaper
import QtQuick
import Quickshell
import Quickshell.Wayland
ShellRoot { PanelWindow { anchors { top: true; bottom: true; left: true; right: true } exclusionMode: ExclusionMode.Ignore; WlrLayershell.layer: WlrLayer.Background; Image { anchors.fill: parent; source: "file://" + Quickshell.env("BACK"); smooth: false } } }
