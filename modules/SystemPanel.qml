// System activity from the bar's values: CPU (graph and a bar per thread),
// memory, temperature and network graphs over the last 2 minutes, usage
// of / and /home, and a process monitor.
pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Quickshell
import qs
import qs.components
import qs.services as Services
import "../lib/format.js" as Format

Dropdown {
    id: root

    panelWidth: Theme.systemPanelWidth
    spacing: 10

    component Card: Rectangle {
        default property alias content: cardColumn.data

        Layout.fillWidth: true
        implicitHeight: cardColumn.implicitHeight + 24
        radius: 14
        color: Theme.tile

        ColumnLayout {
            id: cardColumn
            x: 12
            y: 12
            width: parent.width - 24
            spacing: 8
        }
    }

    component CardHeader: RowLayout {
        property string title: ""
        property string detail: ""
        property string value: ""
        property color valueColor: Theme.text

        Layout.fillWidth: true
        spacing: 8

        UiText {
            Layout.fillWidth: true
            text: parent.title
            font.pixelSize: Theme.panelTextSize
            font.weight: Font.DemiBold
        }

        UiText {
            text: parent.detail
            color: Theme.textSecondary
            font.pixelSize: Theme.panelSmallSize
            tabular: true
        }

        UiText {
            text: parent.value
            color: parent.valueColor
            font.pixelSize: 20
            font.weight: Font.DemiBold
            tabular: true
        }
    }

    Card {
        CardHeader {
            title: "CPU"
            detail: (Services.Cpu.usage.length - 1) + " threads"
            value: Services.Cpu.usage[0] + "%"
        }

        Graph {
            Layout.fillWidth: true
            values: Services.Cpu.history
        }

        // Load per thread.
        RowLayout {
            Layout.fillWidth: true
            Layout.preferredHeight: 24
            spacing: 3

            Repeater {
                model: Services.Cpu.usage.slice(1)

                Item {
                    id: thread

                    required property int modelData

                    Layout.fillWidth: true
                    Layout.fillHeight: true

                    Rectangle {
                        anchors.bottom: parent.bottom
                        width: parent.width
                        height: Math.max(3, parent.height * Math.min(100, thread.modelData) / 100)
                        radius: 2
                        color: Theme.accent
                    }
                }
            }
        }
    }

    Card {
        CardHeader {
            title: "Memory"
            detail: Services.Memory.stats.usedGiB.toFixed(1) + " of " + Services.Memory.stats.totalGiB.toFixed(1) + " GiB"
            value: Services.Memory.stats.percent + "%"
        }

        Graph {
            Layout.fillWidth: true
            values: Services.Memory.history
        }
    }

    Card {
        CardHeader {
            title: "Temperature"
            detail: "ACPI zone"
            value: Services.Temperature.celsius + "°"
            valueColor: Services.Temperature.critical ? Theme.critical : Theme.text
        }

        Graph {
            Layout.fillWidth: true
            values: Services.Temperature.history
            minValue: 20
            maxValue: 100
            color: Services.Temperature.critical ? Theme.critical : Theme.accent
        }
    }

    // Download (accent) and upload (graphSecondary) on one shared scale.
    Card {
        RowLayout {
            Layout.fillWidth: true
            spacing: 8

            UiText {
                Layout.fillWidth: true
                text: "Network"
                font.pixelSize: Theme.panelTextSize
                font.weight: Font.DemiBold
            }

            UiText {
                text: Services.Network.iface || "Disconnected"
                color: Theme.textSecondary
                font.pixelSize: Theme.panelSmallSize
            }

            Repeater {
                model: [
                    {
                        arrow: "↓",
                        color: Theme.accent,
                        rate: Services.NetSpeed.down
                    },
                    {
                        arrow: "↑",
                        color: Theme.graphSecondary,
                        rate: Services.NetSpeed.up
                    }
                ]

                RowLayout {
                    id: rate

                    required property var modelData

                    spacing: 2

                    UiText {
                        text: rate.modelData.arrow
                        color: rate.modelData.color
                        font.pixelSize: Theme.panelTextSize
                        font.weight: Font.DemiBold
                    }

                    // Fixed width so a changing value does not move the row.
                    UiText {
                        id: rateText

                        Layout.preferredWidth: widest.advanceWidth
                        horizontalAlignment: Text.AlignRight
                        text: Format.rate(rate.modelData.rate)
                        font.pixelSize: Theme.panelTextSize
                        font.weight: Font.DemiBold
                        tabular: true

                        TextMetrics {
                            id: widest
                            font: rateText.font
                            text: "000.0 Mbit/s"
                        }
                    }
                }
            }
        }

        Item {
            Layout.fillWidth: true
            implicitHeight: down.implicitHeight

            Graph {
                id: down
                anchors.fill: parent
                values: Services.NetSpeed.downHistory
                maxValue: Services.NetSpeed.graphMax
            }

            Graph {
                anchors.fill: parent
                values: Services.NetSpeed.upHistory
                maxValue: Services.NetSpeed.graphMax
                color: Theme.graphSecondary
            }
        }
    }

    Card {
        UiText {
            text: "Disks"
            font.pixelSize: Theme.panelTextSize
            font.weight: Font.DemiBold
        }

        Repeater {
            model: Services.Disk.mounts

            ColumnLayout {
                id: disk

                required property var modelData
                readonly property string level: Format.stateAtLeast(modelData.percent, Services.Disk.states)
                readonly property color barColor: level === "critical" ? Theme.critical : level === "warning" ? Theme.warning : Theme.accent

                Layout.fillWidth: true
                spacing: 5

                RowLayout {
                    Layout.fillWidth: true

                    UiText {
                        Layout.fillWidth: true
                        text: disk.modelData.mount
                        font.family: "JetBrainsMono NF"
                        font.pixelSize: Theme.panelSmallSize
                    }

                    UiText {
                        text: (disk.modelData.used / 1073741824).toFixed(1) + " of " + (disk.modelData.size / 1073741824).toFixed(1) + " GiB · " + disk.modelData.percent + "%"
                        color: Theme.textSecondary
                        font.pixelSize: Theme.panelSmallSize
                        tabular: true
                    }
                }

                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: 8
                    radius: 4
                    color: Theme.hover

                    Rectangle {
                        width: parent.width * Math.min(100, disk.modelData.percent) / 100
                        height: parent.height
                        radius: 4
                        color: disk.barColor
                    }
                }
            }
        }
    }

    MouseArea {
        id: monitor

        Layout.fillWidth: true
        implicitHeight: 38
        hoverEnabled: true
        onClicked: {
            root.dismiss();
            Quickshell.execDetached(["alacritty", "-e", "htop"]);
        }

        Rectangle {
            anchors.fill: parent
            radius: 12
            color: monitor.pressed ? Theme.pressed : monitor.containsMouse ? Theme.hover : Theme.tile
        }

        UiText {
            anchors.centerIn: parent
            text: "Open Process Monitor"
            font.pixelSize: Theme.panelSmallSize + 1
            font.weight: Font.Medium
        }
    }
}
