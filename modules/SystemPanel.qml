// System activity from the bar's values: CPU (graph and a bar per thread),
// memory, temperature, network and disk speed graphs over the last 2
// minutes, usage of / and /home, and a process monitor.
pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Quickshell
import qs
import qs.components
import qs.services as Services
import "../lib/format.js" as Format
import "../lib/graph.js" as GraphLib

Dropdown {
    id: root

    panelWidth: Theme.systemPanelWidth
    spacing: 10

    // Color of a threshold level ("warning", "critical"), else `normal`.
    function levelColor(level, normal) {
        return level === "critical" ? Theme.critical : level === "warning" ? Theme.warning : normal;
    }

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

    // Two rates in bytes per second on one graph scaled to their history:
    // the first in accent, the second in graphSecondary, a dashed line at
    // the highest of both with its value above. `bits` shows them in bit/s (network), else in
    // B/s (disks).
    component RateCard: Card {
        id: rateCard

        property string title: ""
        property string detail: ""
        property var labels: ["", ""]
        property var rates: [0, 0]
        property var histories: [[], []]
        property bool bits: false
        // Lowest top of the scale, in bytes per second.
        property real floor: 0

        readonly property var colors: [Theme.accent, Theme.graphSecondary]
        readonly property real scaleTop: GraphLib.scaleMax(histories, 0, floor, GraphLib.fillBelowLabel(Theme.graphHeight, Theme.graphLabelRoom, Theme.graphPeak))

        function format(bytesPerSec) {
            return bits ? Format.bitRate(bytesPerSec) : Format.byteRate(bytesPerSec);
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: 8

            UiText {
                Layout.fillWidth: true
                Layout.minimumWidth: implicitWidth
                text: rateCard.title
                font.pixelSize: Theme.panelTextSize
                font.weight: Font.DemiBold
            }

            UiText {
                text: rateCard.detail
                color: Theme.textSecondary
                font.pixelSize: Theme.panelSmallSize
            }

            Repeater {
                model: 2

                RowLayout {
                    id: rate

                    required property int index

                    spacing: 2

                    UiText {
                        text: rateCard.labels[rate.index]
                        color: rateCard.colors[rate.index]
                        font.pixelSize: Theme.panelTextSize
                        font.weight: Font.DemiBold
                    }

                    // Fixed width so a changing value does not move the row.
                    UiText {
                        id: rateText

                        Layout.preferredWidth: widest.advanceWidth
                        horizontalAlignment: Text.AlignRight
                        text: rateCard.format(rateCard.rates[rate.index])
                        font.pixelSize: Theme.panelTextSize
                        font.weight: Font.DemiBold
                        tabular: true

                        TextMetrics {
                            id: widest
                            font: rateText.font
                            text: rateCard.bits ? "000.0 Mbit/s" : "000.0 MB/s"
                        }
                    }
                }
            }
        }

        Item {
            Layout.fillWidth: true
            implicitHeight: Theme.graphHeight

            Repeater {
                model: 2

                Graph {
                    required property int index

                    anchors.fill: parent
                    values: rateCard.histories[index]
                    maxValue: rateCard.scaleTop
                    color: rateCard.colors[index]
                    // Once, on the graph drawn last.
                    marks: index === 1 ? GraphLib.markLines(rateCard.histories, 0, maxValue, height, [], Theme.graphLineGap).map(line => ({
                                value: line.value,
                                color: Theme.graphGuide,
                                label: rateCard.format(line.value),
                                labelColor: Theme.textSecondary
                            })) : []
                }
            }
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
            guides: [0, 100]
        }

        // Load per thread, on a track like the disk bars.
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
                        anchors.fill: parent
                        radius: 2
                        color: Theme.hover
                    }

                    Rectangle {
                        anchors.bottom: parent.bottom
                        width: parent.width
                        height: Math.max(2, parent.height * Math.min(100, thread.modelData) / 100)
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

        // Percent of total RAM: 100 is the top.
        Graph {
            Layout.fillWidth: true
            values: Services.Memory.history
            guides: [0, 100]
        }
    }

    Card {
        CardHeader {
            title: "Temperature"
            detail: "CPU package"
            value: Services.Temperature.celsius + "°"
            valueColor: root.levelColor(Services.Temperature.level, Theme.text)
        }

        // Yellow and red above the thresholds. Dashed lines (GraphLib.
        // markLines): the highest value, in the color of its level with the
        // value above, and the highest threshold it reached.
        Graph {
            readonly property var thresholds: Services.Temperature.states

            Layout.fillWidth: true
            values: Services.Temperature.history
            minValue: 20
            maxValue: GraphLib.scaleMax([values], minValue, 60, GraphLib.fillBelowLabel(Theme.graphHeight, Theme.graphLabelRoom, Theme.graphPeak))
            bands: [
                {
                    value: thresholds.warning,
                    color: Theme.warning
                },
                {
                    value: thresholds.critical,
                    color: Theme.critical
                }
            ]
            marks: GraphLib.markLines([values], minValue, maxValue, height, [
                    {
                        name: "warning",
                        value: thresholds.warning
                    },
                    {
                        name: "critical",
                        value: thresholds.critical
                    }
                ], Theme.graphLineGap).map(line => ({
                        value: line.value,
                        color: root.levelColor(line.level, Theme.graphGuide),
                        label: line.peak ? line.value + "°" : "",
                        labelColor: root.levelColor(line.level, Theme.textSecondary)
                    }))
        }
    }

    RateCard {
        title: "Network"
        detail: Services.Network.iface || "Disconnected"
        labels: ["↓", "↑"]
        rates: [Services.NetSpeed.down, Services.NetSpeed.up]
        histories: [Services.NetSpeed.downHistory, Services.NetSpeed.upHistory]
        bits: true
        floor: 125000 // 1 Mbit/s
    }

    RateCard {
        title: "Disk I/O"
        detail: Services.DiskSpeed.devices
        labels: ["R", "W"]
        rates: [Services.DiskSpeed.read, Services.DiskSpeed.written]
        histories: [Services.DiskSpeed.readHistory, Services.DiskSpeed.writtenHistory]
        floor: 1000000 // 1 MB/s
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
