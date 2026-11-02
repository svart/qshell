// RAM use percent; tooltip "used/total GiB used" with one decimal (waybar config).
import QtQuick
import qs
import qs.components
import qs.services as Services
import "../lib/format.js" as Format

BarText {
    id: root

    text: Format.render(Theme.memoryFormat, {
        percentage: Services.Memory.stats.percent
    })

    HoverHandler {
        id: hover
    }

    Tooltip {
        target: root
        hovered: hover.hovered

        ThemedText {
            text: Format.render(Theme.memoryTooltipFormat, {
                used: Services.Memory.stats.usedGiB.toFixed(1),
                total: Services.Memory.stats.totalGiB.toFixed(1)
            })
        }
    }
}
