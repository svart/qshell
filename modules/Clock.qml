// Clock: date and time in the bar; calendar and other zones on hover; click opens gnome-calendar.
import QtQuick
import Quickshell
import qs.components
import qs.services
import "../lib/tz.js" as Tz

BarText {
    id: root

    text: Qt.formatDateTime(Time.now, "ddd yyyy-MM-dd HH:mm t")

    HoverHandler {
        id: hover
    }

    TapHandler {
        onTapped: Quickshell.execDetached(["gnome-calendar"])
    }

    Tooltip {
        target: root
        hovered: hover.hovered

        CalendarGrid {
            today: Time.now
        }

        // Blank line between calendar and zone list (waybar: "\n\n").
        ThemedText {
            text: " "
        }

        Repeater {
            model: Time.zones

            ThemedText {
                required property var modelData
                text: modelData.name + " " + Qt.formatDateTime(Tz.inZone(Time.now, modelData.offsetMinutes), "ddd HH:mm")
            }
        }
    }
}
