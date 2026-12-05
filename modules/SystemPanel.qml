// System activity from the bar's values: CPU (graph and a bar per thread),
// GPU engine load, memory, temperature, network and disk speed over the last 2
// minutes, usage of configured filesystems, and a process monitor.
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
    spacing: Theme.px(10)
    readonly property var tiles: Config.values.systemMonitor.tiles

    // Color of a threshold level ("warning", "critical"), else `normal`.
    function levelColor(level, normal) {
        return level === "critical" ? Theme.critical : level === "warning" ? Theme.warning : normal;
    }

    component Card: Rectangle {
        default property alias content: cardColumn.data

        Layout.fillWidth: true
        implicitHeight: cardColumn.implicitHeight + 24
        radius: Theme.px(14)
        color: Theme.tile

        ColumnLayout {
            id: cardColumn
            x: 12
            y: 12
            width: parent.width - 24
            spacing: Theme.px(8)
        }
    }

    component CardHeader: RowLayout {
        property string title: ""
        property string detail: ""
        property string value: ""
        property color valueColor: Theme.text

        Layout.fillWidth: true
        spacing: Theme.px(8)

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
            font.pixelSize: Theme.px(20)
            font.weight: Font.DemiBold
            tabular: true
        }
    }

    // Two rates in bytes per second on one graph scaled to their history:
    // the first in accent, the second in graphSecondary, a dashed line at
    // the highest of both with its value. `bits` shows them in bit/s (network), else in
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

        function format(bytesPerSec) {
            return bits ? Format.bitRate(bytesPerSec) : Format.byteRate(bytesPerSec);
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: Theme.px(8)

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

                    spacing: Theme.px(2)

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

        Graph {
            id: rateGraph

            Layout.fillWidth: true
            series: [0, 1].map(i => ({
                        values: rateCard.histories[i],
                        color: rateCard.colors[i]
                    }))
            autoScale: true
            floor: rateCard.floor
            peakText: rateCard.format(rateGraph.peak)
        }
    }

    Card {
        visible: root.tiles.cpu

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
            Layout.preferredHeight: Theme.px(24)
            spacing: Theme.px(3)

            Repeater {
                model: Services.Cpu.usage.slice(1)

                Item {
                    id: thread

                    required property int modelData

                    Layout.fillWidth: true
                    Layout.fillHeight: true

                    Rectangle {
                        anchors.fill: parent
                        radius: Theme.px(2)
                        color: Theme.hover
                    }

                    Rectangle {
                        anchors.bottom: parent.bottom
                        width: parent.width
                        height: Math.max(2, parent.height * Math.min(100, thread.modelData) / 100)
                        radius: Theme.px(2)
                        color: Theme.accent
                    }
                }
            }
        }
    }

    Card {
        id: gpuCard

        visible: root.tiles.gpu

        readonly property var engines: Services.Gpu.visibleEngines
        readonly property bool ready: engines.some(engine => engine.history.length > 0)
        readonly property bool allHidden: Services.Gpu.engines.length > 0 && engines.length === 0
        readonly property string error: allHidden ? "" : Services.Gpu.error

        function engineColor(index) {
            return Theme.gpuGraphColors[index % Theme.gpuGraphColors.length];
        }

        CardHeader {
            title: "GPU Engines"
            value: !gpuCard.ready && gpuCard.error !== "" ? "Unavailable" : ""
            valueColor: Theme.warning
        }

        Graph {
            visible: gpuCard.ready
            Layout.fillWidth: true
            filled: false
            series: gpuCard.engines.map((engine, index) => ({
                        values: engine.history,
                        color: gpuCard.engineColor(index)
                    }))
            guides: [0, 100]
        }

        GridLayout {
            visible: gpuCard.ready
            Layout.fillWidth: true
            columns: 3
            uniformCellWidths: true
            rowSpacing: Theme.px(4)
            columnSpacing: Theme.px(8)

            Repeater {
                model: gpuCard.engines

                RowLayout {
                    id: engine

                    required property int index
                    required property var modelData

                    Layout.fillWidth: true
                    spacing: Theme.px(4)

                    Rectangle {
                        implicitWidth: Theme.graphLegendSwatch
                        implicitHeight: implicitWidth
                        radius: implicitWidth / 2
                        color: gpuCard.engineColor(engine.index)
                    }

                    UiText {
                        Layout.fillWidth: true
                        text: engine.modelData.label
                        font.pixelSize: Theme.panelSmallSize
                    }

                    UiText {
                        text: engine.modelData.usage === undefined ? "—" : engine.modelData.usage.toFixed(0) + "%"
                        font.pixelSize: Theme.panelSmallSize
                        tabular: true
                    }
                }
            }
        }

        UiText {
            visible: !gpuCard.ready || gpuCard.error !== ""
            Layout.fillWidth: true
            Layout.minimumHeight: gpuCard.ready ? implicitHeight : Theme.graphHeight
            verticalAlignment: Text.AlignVCenter
            wrapMode: Text.WordWrap
            text: gpuCard.error || (gpuCard.allHidden ? "No GPU engines selected." : "Waiting for the first GPU load sample…")
            color: Theme.textSecondary
            font.pixelSize: Theme.panelTextSize
        }
    }

    Card {
        visible: root.tiles.memory

        CardHeader {
            title: "Memory"
            detail: Services.Memory.stats.usedGiB.toFixed(1) + " of " + Services.Memory.stats.totalGiB.toFixed(1) + " GiB"
            value: Services.Memory.stats.percent + "%"
        }

        // Percent of total RAM, scaled to its history (at least 20 %). The
        // highest-value line turns red when RAM was full.
        Graph {
            id: memoryGraph

            Layout.fillWidth: true
            values: Services.Memory.history
            autoScale: true
            floor: 20
            thresholds: [
                {
                    name: "critical",
                    value: 100,
                    color: Theme.critical
                }
            ]
            peakText: memoryGraph.peak + "%"
        }
    }

    Card {
        visible: root.tiles.temperature

        CardHeader {
            title: "Temperature"
            detail: "CPU package"
            value: Services.Temperature.celsius + "°"
            valueColor: root.levelColor(Services.Temperature.level, Theme.text)
        }

        // Yellow and red above the thresholds.
        Graph {
            id: temperatureGraph

            Layout.fillWidth: true
            values: Services.Temperature.history
            minValue: 20
            autoScale: true
            floor: 60
            thresholds: [
                {
                    name: "warning",
                    value: Services.Temperature.states.warning,
                    color: Theme.warning
                },
                {
                    name: "critical",
                    value: Services.Temperature.states.critical,
                    color: Theme.critical
                }
            ]
            peakText: temperatureGraph.peak + "°"
        }
    }

    RateCard {
        visible: root.tiles.network

        title: "Network"
        detail: Services.Network.iface || "Disconnected"
        labels: ["↓", "↑"]
        rates: [Services.NetSpeed.down, Services.NetSpeed.up]
        histories: [Services.NetSpeed.downHistory, Services.NetSpeed.upHistory]
        bits: true
        floor: 1250 // 10 kbit/s
    }

    RateCard {
        visible: root.tiles.diskIo

        title: "Disk I/O"
        detail: Services.DiskSpeed.devices
        labels: ["R", "W"]
        rates: [Services.DiskSpeed.read, Services.DiskSpeed.written]
        histories: [Services.DiskSpeed.readHistory, Services.DiskSpeed.writtenHistory]
        floor: 1000000 // 1 MB/s
    }

    Card {
        visible: root.tiles.disks

        UiText {
            text: "Disks"
            font.pixelSize: Theme.panelTextSize
            font.weight: Font.DemiBold
        }

        UiText {
            visible: Services.Disk.paths.length === 0
            text: "No folders selected."
            color: Theme.textSecondary
            font.pixelSize: Theme.panelSmallSize
        }

        Repeater {
            model: Services.Disk.paths

            delegate: ColumnLayout {
                id: disk

                required property string modelData
                readonly property var sample: Services.Disk.mounts.find(mount => mount.mount === modelData)

                readonly property string level: sample ? Format.stateAtLeast(sample.percent, Services.Disk.states) : ""
                readonly property color barColor: level === "critical" ? Theme.critical : level === "warning" ? Theme.warning : Theme.accent

                Layout.fillWidth: true
                spacing: Theme.px(5)

                RowLayout {
                    Layout.fillWidth: true

                    UiText {
                        Layout.fillWidth: true
                        elide: Text.ElideMiddle
                        text: disk.modelData
                        font.family: "JetBrainsMono NF"
                        font.pixelSize: Theme.panelSmallSize
                    }

                    UiText {
                        text: disk.sample ? (disk.sample.used / 1073741824).toFixed(1) + " of " + (disk.sample.size / 1073741824).toFixed(1) + " GiB · " + disk.sample.percent + "%" : "Unavailable"
                        color: Theme.textSecondary
                        font.pixelSize: Theme.panelSmallSize
                        tabular: true
                    }
                }

                Rectangle {
                    visible: !!disk.sample
                    Layout.fillWidth: true
                    implicitHeight: Theme.px(8)
                    radius: Theme.px(4)
                    color: Theme.hover

                    Rectangle {
                        width: parent.width * Math.min(100, disk.sample?.percent ?? 0) / 100
                        height: parent.height
                        radius: Theme.px(4)
                        color: disk.barColor
                    }
                }
            }
        }
    }

    UiText {
        visible: !Object.values(root.tiles).some(Boolean)
        text: "No system monitor tiles selected."
        color: Theme.textSecondary
        font.pixelSize: Theme.panelTextSize
    }

    MouseArea {
        id: monitor

        visible: root.tiles.processes
        Layout.fillWidth: true
        implicitHeight: Theme.px(38)
        hoverEnabled: true
        onClicked: {
            root.dismiss();
            Quickshell.execDetached(["alacritty", "-e", "htop"]);
        }

        Rectangle {
            anchors.fill: parent
            radius: Theme.px(12)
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
