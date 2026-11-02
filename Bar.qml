// The top bar on one screen. Modules are added to the left and right rows.
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import qs.components

PanelWindow {
    id: bar

    anchors {
        top: true
        left: true
        right: true
    }
    implicitHeight: Theme.barHeight
    color: Theme.barBackground
    WlrLayershell.namespace: "qshell-bar"

    RowLayout {
        id: left
        anchors {
            left: parent.left
            top: parent.top
            bottom: parent.bottom
        }
        spacing: 0
    }

    RowLayout {
        id: right
        anchors {
            right: parent.right
            top: parent.top
            bottom: parent.bottom
        }
        spacing: 0

        BarText {
            text: "qshell"
        }
        Separator {}
        BarText {
            text: "skeleton"
        }
    }
}
