// Bluetooth popup under the bar icon, in the notification palette: power
// switch, paired devices (click connects or disconnects), nearby devices
// while scanning (click pairs, trusts and connects), and blueman's manager
// for everything else. Opened through Menus like the tray menus, so one
// popup is open at a time and a click outside or on the bar closes it.
pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import Quickshell
import Quickshell.Bluetooth
import Quickshell.Wayland
import Quickshell.Widgets
import qs
import qs.components
import qs.services as Services
import "../lib/bluetooth.js" as BtLib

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

    // One device: icon, name, status; click acts.
    component DeviceRow: MouseArea {
        id: row

        required property BluetoothDevice device
        property string detail: BtLib.status(device)

        Layout.fillWidth: true
        implicitHeight: 40
        hoverEnabled: true

        Rectangle {
            anchors.fill: parent
            radius: 8
            color: row.containsMouse ? Theme.notificationButton : "transparent"
        }

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 8
            anchors.rightMargin: 8
            spacing: 10

            Rectangle {
                implicitWidth: 28
                implicitHeight: 28
                radius: 14
                color: row.device.connected ? Theme.notificationLink : Theme.notificationButton

                IconImage {
                    anchors.centerIn: parent
                    implicitSize: 16
                    source: Quickshell.iconPath((row.device.icon || "bluetooth") + "-symbolic", true) || Quickshell.iconPath("bluetooth-symbolic", true)
                    // Symbolic icon in white on blue, else in the text color.
                    layer.enabled: true
                    layer.effect: MultiEffect {
                        brightness: row.device.connected || Theme.dark ? 1.0 : 0.0
                        colorization: 1.0
                        colorizationColor: row.device.connected ? "white" : Theme.notificationText
                    }
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 0

                Label {
                    Layout.fillWidth: true
                    text: row.device.name
                    font.weight: Font.Medium
                }

                Label {
                    Layout.fillWidth: true
                    text: row.detail
                    color: Theme.notificationSecondary
                    font.pixelSize: Theme.notificationSmallSize
                }
            }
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

            Label {
                Layout.leftMargin: 4
                visible: Services.Bluetooth.enabled && Services.Bluetooth.paired.length > 0
                text: "Devices"
                color: Theme.notificationSecondary
                font.pixelSize: Theme.notificationSmallSize
                font.weight: Font.DemiBold
            }

            Repeater {
                model: Services.Bluetooth.enabled ? Services.Bluetooth.paired : []

                DeviceRow {
                    required property BluetoothDevice modelData
                    device: modelData
                    onClicked: Services.Bluetooth.toggleDevice(modelData)
                }
            }

            RowLayout {
                Layout.fillWidth: true
                Layout.leftMargin: 4
                Layout.rightMargin: 4
                visible: Services.Bluetooth.enabled

                Label {
                    Layout.fillWidth: true
                    text: "Nearby devices"
                    color: Theme.notificationSecondary
                    font.pixelSize: Theme.notificationSmallSize
                    font.weight: Font.DemiBold
                }

                Label {
                    text: Services.Bluetooth.scanning ? "Stop" : "Scan"
                    color: Theme.notificationLink
                    font.pixelSize: Theme.notificationSmallSize
                    font.weight: Font.DemiBold

                    MouseArea {
                        anchors.fill: parent
                        anchors.margins: -6
                        onClicked: Services.Bluetooth.setScanning(!Services.Bluetooth.scanning)
                    }
                }
            }

            Label {
                Layout.fillWidth: true
                Layout.leftMargin: 4
                visible: Services.Bluetooth.scanning && Services.Bluetooth.nearby.length === 0
                text: "Searching…"
                color: Theme.notificationSecondary
                font.pixelSize: Theme.notificationSmallSize
            }

            Repeater {
                model: Services.Bluetooth.enabled ? Services.Bluetooth.nearby : []

                DeviceRow {
                    required property BluetoothDevice modelData
                    device: modelData
                    detail: modelData.pairing ? "Pairing…" : "Click to pair"
                    onClicked: Services.Bluetooth.pair(modelData)
                }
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
