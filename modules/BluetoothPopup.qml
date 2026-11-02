// Bluetooth popup under the bar icon, in the notification palette: power
// switch, paired devices (click connects or disconnects), nearby devices
// while scanning (click pairs, trusts and connects), and blueman's manager
// for everything else. Opened through Menus like the tray menus, so one
// popup is open at a time and a click outside or on the bar closes it.
pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Bluetooth
import Quickshell.Wayland
import qs
import qs.components
import qs.services as Services

PopupWindow {
    id: root

    property Item anchorItem: null

    function dismiss() {
        visible = false;
    }

    // The linter cannot resolve PopupAnchor (see Tooltip.qml).
    // qmllint disable missing-property
    anchor.item: anchorItem
    anchor.edges: Edges.Bottom
    anchor.gravity: Edges.Bottom
    // qmllint enable missing-property
    grabFocus: true
    color: "transparent"
    implicitWidth: Theme.bluetoothPopupWidth
    implicitHeight: card.height
    BackgroundEffect.blurRegion: Region {
        item: card
        radius: Theme.bluetoothPopupRadius
    }

    onVisibleChanged: {
        if (!visible) {
            Services.Bluetooth.setScanning(false);
            Menus.hidden(root);
        }
    }

    component Label: Text {
        color: Theme.notificationText
        font.family: Theme.uiFontFamily
        font.pixelSize: Theme.notificationBodySize
        elide: Text.ElideRight
        textFormat: Text.PlainText
    }

    component Divider: Rectangle {
        Layout.fillWidth: true
        implicitHeight: 1
        color: Theme.notificationBorder
    }

    component Switch: Rectangle {
        id: sw

        property bool checked: false
        signal toggled

        implicitWidth: 38
        implicitHeight: 22
        radius: height / 2
        color: checked ? Theme.notificationLink : Theme.notificationButtonHover

        Rectangle {
            x: sw.checked ? sw.width - width - 2 : 2
            y: 2
            width: sw.height - 4
            height: width
            radius: width / 2
            color: "white"

            Behavior on x {
                NumberAnimation {
                    duration: 120
                }
            }
        }

        MouseArea {
            anchors.fill: parent
            onClicked: sw.toggled()
        }
    }

    Rectangle {
        id: card

        width: parent.width
        height: content.implicitHeight + 24
        radius: Theme.bluetoothPopupRadius
        color: Theme.notificationBackground
        border.width: 1
        border.color: Theme.notificationBorder

        Item {
            anchors.fill: parent
            focus: root.visible
            Keys.onEscapePressed: root.dismiss()
        }

        ColumnLayout {
            id: content

            x: 12
            y: 12
            width: parent.width - 24
            spacing: 8

            RowLayout {
                Layout.fillWidth: true
                Layout.leftMargin: 4
                Layout.rightMargin: 4

                Label {
                    Layout.fillWidth: true
                    text: "Bluetooth"
                    font.pixelSize: Theme.notificationSummarySize + 1
                    font.weight: Font.Bold
                }

                Switch {
                    checked: Services.Bluetooth.enabled
                    onToggled: Services.Bluetooth.setEnabled(!Services.Bluetooth.enabled)
                }
            }

            Label {
                Layout.fillWidth: true
                Layout.leftMargin: 4
                visible: !Services.Bluetooth.enabled
                text: Services.Bluetooth.adapter?.state === BluetoothAdapterState.Blocked ? "Bluetooth is blocked (radio switch)." : "Bluetooth is off."
                color: Theme.notificationSecondary
            }

            Divider {
                visible: Services.Bluetooth.enabled
            }

            BluetoothDevices {
                Layout.fillWidth: true
                visible: Services.Bluetooth.enabled
            }

            Divider {}

            MouseArea {
                Layout.fillWidth: true
                implicitHeight: 32
                hoverEnabled: true
                onClicked: {
                    root.dismiss();
                    Quickshell.execDetached(["blueman-manager"]);
                }

                Rectangle {
                    anchors.fill: parent
                    radius: 8
                    color: parent.containsMouse ? Theme.notificationButton : "transparent"
                }

                Label {
                    anchors.verticalCenter: parent.verticalCenter
                    x: 8
                    text: "Bluetooth Settings…"
                }
            }
        }
    }
}
