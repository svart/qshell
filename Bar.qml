// The top bar on one screen. Modules are added to the left and right rows.
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import qs.components
import qs.modules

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

        Taskbar {
            screen: bar.screen
        }
    }

    RowLayout {
        id: right
        anchors {
            right: parent.right
            top: parent.top
            bottom: parent.bottom
        }
        spacing: 0

        Tray {}
        Separator {}
        Language {}
        Separator {}
        Audio {}
        Separator {}
        Backlight {}
        Separator {}
        Network {}
        Separator {}
        // Bluetooth (Features.qml): a Loader, so an instance without it
        // never touches BlueZ.
        Loader {
            active: Features.bluetooth
            visible: active
            Layout.fillHeight: true
            sourceComponent: Bluetooth {}
        }
        Separator {
            visible: Features.bluetooth
        }
        PowerProfile {}
        Separator {}
        Temperature {}
        Separator {}
        Cpu {}
        Separator {}
        Memory {}
        Separator {}
        Disk {}
        Separator {}
        Battery {}
        Separator {}
        Clock {}

        // Notification button (Features.qml): a Loader, so an instance with
        // notifications off never creates the notification daemon.
        Separator {
            visible: Features.notifications
        }
        Loader {
            active: Features.notifications
            visible: active
            Layout.fillHeight: true
            Layout.leftMargin: Theme.moduleMargin
            Layout.rightMargin: Theme.moduleMargin
            sourceComponent: NotificationBadge {}
        }
    }

    // Sees every press on the bar first: closes an open menu (the compositor
    // does not, since the bar is our own surface), then lets the press
    // continue to the module underneath.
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
