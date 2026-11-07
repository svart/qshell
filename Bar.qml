// The bar on one screen: one full-width frosted strip along the top edge.
// Left: workspace groups; center: clock; right: tray, layout, AI agents,
// system values, status, notifications.
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import qs.components
import qs.modules
import qs.services as Services

PanelWindow {
    id: bar

    anchors {
        top: true
        left: true
        right: true
    }
    implicitHeight: Theme.barHeight
    color: "transparent"
    WlrLayershell.namespace: "qshell-bar"
    BackgroundEffect.blurRegion: Region {
        item: background
    }

    // Keep awake (control center tile): the bar is always visible, so its
    // surface can hold the idle inhibitor.
    IdleInhibitor {
        window: bar
        enabled: Services.KeepAwake.on
    }

    Rectangle {
        id: background
        anchors.fill: parent
        color: Theme.glassBar

        // A hairline along the bottom edge.
        Rectangle {
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            height: 1
            color: Theme.glassBorder
        }
    }

    Workspaces {
        anchors.left: parent.left
        anchors.leftMargin: 4
        anchors.verticalCenter: parent.verticalCenter
        screen: bar.screen
    }

    ClockButton {
        anchors.centerIn: parent
    }

    RowLayout {
        anchors.right: parent.right
        anchors.rightMargin: 4
        anchors.verticalCenter: parent.verticalCenter
        spacing: 4

        Tray {}

        Rectangle {
            Layout.preferredWidth: 1
            Layout.preferredHeight: 16
            color: Theme.divider
        }

        LayoutPill {
            Layout.leftMargin: 4
            Layout.rightMargin: 2
        }

        AgentsButton {}

        Rectangle {
            Layout.preferredWidth: 1
            Layout.preferredHeight: 16
            color: Theme.divider
        }

        SystemValues {}

        Rectangle {
            Layout.preferredWidth: 1
            Layout.preferredHeight: 16
            color: Theme.divider
        }

        StatusButton {}

        Loader {
            active: Features.notifications
            visible: active
            Layout.alignment: Qt.AlignVCenter
            sourceComponent: BellButton {}
        }
    }

    // Sees every press on the bar first: closes an open menu or dropdown
    // (the compositor does not, since the bar is our own surface), then lets
    // the press continue.
    MouseArea {
        anchors.fill: parent
        z: 1
        acceptedButtons: Qt.AllButtons
        onPressed: mouse => {
            Menus.press();
            mouse.accepted = false;
        }
    }
}
