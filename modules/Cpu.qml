// CPU usage; tooltip lists total and per-core usage (waybar default).
import QtQuick
import qs
import qs.components
import qs.services as Services
import "../lib/format.js" as Format
import "../lib/proc.js" as Proc

BarText {
    id: root

    text: Format.render(Theme.cpuFormat, {
        usage: Services.Cpu.usage[0]
    })

    HoverHandler {
        id: hover
    }

    Tooltip {
        target: root
        hovered: hover.hovered

        ThemedText {
            text: Proc.cpuTooltip(Services.Cpu.usage)
        }
    }
}
