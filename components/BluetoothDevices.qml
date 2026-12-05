// Bluetooth device lists: paired devices (click connects or disconnects)
// and, with Scan, nearby devices (click trusts, pairs and connects). Used by
// the control center's Bluetooth page and the old bar's popup.
pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import Quickshell
import Quickshell.Bluetooth
import Quickshell.Widgets
import qs
import qs.services as Services
import "../lib/bluetooth.js" as BtLib

ColumnLayout {
    id: root

    spacing: Theme.px(6)

    component SectionLabel: UiText {
        Layout.leftMargin: Theme.px(4)
        color: Theme.textSecondary
        font.pixelSize: Theme.panelSmallSize
        font.weight: Font.DemiBold
    }

    component DeviceRow: MouseArea {
        id: row

        required property BluetoothDevice device
        property string detail: BtLib.status(device)

        Layout.fillWidth: true
        implicitHeight: Theme.px(46)
        hoverEnabled: true

        Rectangle {
            anchors.fill: parent
            radius: Theme.px(10)
            color: row.containsMouse ? Theme.hover : "transparent"
        }

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: Theme.px(8)
            anchors.rightMargin: Theme.px(8)
            spacing: Theme.px(10)

            Rectangle {
                implicitWidth: Theme.px(32)
                implicitHeight: Theme.px(32)
                radius: Theme.px(16)
                color: row.device.connected ? Theme.accent : Theme.hover

                IconImage {
                    anchors.centerIn: parent
                    implicitSize: 18
                    source: Quickshell.iconPath((row.device.icon || "bluetooth") + "-symbolic", true) || Quickshell.iconPath("bluetooth-symbolic", true)
                    // Symbolic icon in white on the accent, else in the text color.
                    layer.enabled: true
                    layer.effect: MultiEffect {
                        brightness: row.device.connected || Theme.dark ? 1.0 : 0.0
                        colorization: 1.0
                        colorizationColor: row.device.connected ? Theme.accentText : Theme.text
                    }
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 0

                UiText {
                    Layout.fillWidth: true
                    text: row.device.name
                    font.pixelSize: Theme.panelTextSize
                    font.weight: Font.Medium
                    elide: Text.ElideRight
                }

                UiText {
                    Layout.fillWidth: true
                    text: row.detail
                    color: Theme.textSecondary
                    font.pixelSize: Theme.panelSmallSize
                    elide: Text.ElideRight
                }
            }
        }
    }

    SectionLabel {
        visible: Services.Bluetooth.paired.length > 0
        text: "Devices"
    }

    Repeater {
        model: Services.Bluetooth.paired

        DeviceRow {
            required property BluetoothDevice modelData
            device: modelData
            onClicked: Services.Bluetooth.toggleDevice(modelData)
        }
    }

    RowLayout {
        Layout.fillWidth: true
        Layout.topMargin: Theme.px(4)

        SectionLabel {
            Layout.fillWidth: true
            text: "Nearby devices"
        }

        UiText {
            Layout.rightMargin: Theme.px(4)
            text: Services.Bluetooth.scanning ? "Stop" : "Scan"
            color: Theme.accent
            font.pixelSize: Theme.panelSmallSize
            font.weight: Font.DemiBold

            MouseArea {
                anchors.fill: parent
                anchors.margins: -6
                onClicked: Services.Bluetooth.setScanning(!Services.Bluetooth.scanning)
            }
        }
    }

    SectionLabel {
        visible: Services.Bluetooth.scanning && Services.Bluetooth.nearby.length === 0
        text: "Searching…"
        font.weight: Font.Normal
    }

    Repeater {
        model: Services.Bluetooth.nearby

        DeviceRow {
            required property BluetoothDevice modelData
            device: modelData
            detail: modelData.pairing ? "Pairing…" : "Click to pair"
            onClicked: Services.Bluetooth.pair(modelData)
        }
    }
}
