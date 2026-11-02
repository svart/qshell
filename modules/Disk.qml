// Disk use of /home; yellow at warning, red at critical; tooltip used/total.
import QtQuick
import qs
import qs.components
import qs.services as Services
import "../lib/format.js" as Format

BarText {
    id: root

    readonly property string diskState: Format.stateAtLeast(Services.Disk.percentUsed, Services.Disk.states)

    visible: Services.Disk.size > 0
    text: Format.render(Theme.diskFormat, {
        percentage_used: Services.Disk.percentUsed
    })
    color: Theme.diskStateColors[diskState] ?? Theme.foreground

    HoverHandler {
        id: hover
    }

    Tooltip {
        target: root
        hovered: hover.hovered

        ThemedText {
            text: Format.render(Theme.diskTooltipFormat, {
                used: Format.powFormat(Services.Disk.used, "B", true),
                total: Format.powFormat(Services.Disk.size, "B", true)
            })
        }
    }
}
