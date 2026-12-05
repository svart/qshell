// CPU, memory, temperature and disk in the bar. Temperature and disk (the
// fullest configured filesystem) turn yellow and red at their thresholds. Click
// opens system activity.
import QtQuick
import QtQuick.Layouts
import qs
import qs.components
import qs.services as Services
import "../lib/format.js" as Format

BarButton {
    id: root

    readonly property var disk: Services.Disk.fullest
    readonly property string diskState: disk ? Format.stateAtLeast(disk.percent, Services.Disk.states) : ""
    readonly property color diskColor: diskState === "critical" ? Theme.critical : diskState === "warning" ? Theme.warning : Theme.text
    readonly property color temperatureColor: Services.Temperature.level === "critical" ? Theme.critical : Services.Temperature.level === "warning" ? Theme.warning : Theme.text

    spacing: Theme.px(14)
    open: panel.visible
    accessibleName: "System"
    onClicked: Menus.toggle(panel)

    SystemPanel {
        id: panel
        anchorItem: root
    }

    component Value: RowLayout {
        property alias icon: valueIcon.name
        property alias text: valueText.text
        property color color: Theme.text

        spacing: Theme.px(5)

        Icon {
            id: valueIcon
            size: Theme.barValueIconSize
            color: parent.color
        }

        // At least two digits wide, right-aligned, so 9% -> 10% does not
        // move the bar.
        UiText {
            font.pixelSize: Theme.barFontSize
            id: valueText
            Layout.preferredWidth: twoDigits.advanceWidth
            horizontalAlignment: Text.AlignRight
            color: parent.color
            font.weight: Font.Medium
            tabular: true

            TextMetrics {
                id: twoDigits
                font: valueText.font
                text: valueText.text.replace(/\d+/, d => d.padStart(2, "0"))
            }
        }
    }

    Value {
        icon: "cpu"
        text: Services.Cpu.usage[0] + "%"
    }

    Value {
        icon: "memory"
        text: Services.Memory.stats.percent + "%"
    }

    Value {
        icon: "thermometer"
        text: Services.Temperature.celsius + "°"
        color: root.temperatureColor
    }

    Value {
        icon: "disk"
        text: root.disk ? root.disk.percent + "%" : "–"
        color: root.diskColor
    }

    Tooltip {
        target: root
        hovered: root.containsMouse

        TooltipText {
            text: "CPU " + Services.Cpu.usage[0] + "%  ·  Memory " + Services.Memory.stats.usedGiB.toFixed(1) + " of " + Services.Memory.stats.totalGiB.toFixed(1) + " GiB  ·  " + Services.Temperature.celsius + " °C\n" + Services.Disk.mounts.map(m => m.mount + " " + m.percent + "%").join("  ·  ")
        }
    }
}
