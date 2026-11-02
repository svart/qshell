// Temperature; red at the critical threshold; tooltip repeats the value (waybar default).
import QtQuick
import qs
import qs.components
import qs.services as Services
import "../lib/format.js" as Format

BarText {
    id: root

    text: Format.render(Theme.temperatureFormat, {
        temperatureC: Services.Temperature.celsius
    })
    color: Services.Temperature.critical ? Theme.temperatureCriticalColor : Theme.foreground

    HoverHandler {
        id: hover
    }

    Tooltip {
        target: root
        hovered: hover.hovered

        ThemedText {
            text: Services.Temperature.celsius + "°C"
        }
    }
}
