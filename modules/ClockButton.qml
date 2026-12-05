// Date and time in the bar center, in the zone chosen in the settings
// (Clock page; the city shows when it is not local). Click opens the calendar.
import QtQuick
import qs
import qs.components
import qs.services as Services

BarButton {
    id: root

    padding: Theme.px(11)
    spacing: Theme.px(8)
    open: calendar.visible
    accessibleName: "Clock"
    onClicked: Menus.toggle(calendar)

    CalendarPanel {
        id: calendar
        anchorItem: root
    }

    UiText {
        font.pixelSize: Theme.barFontSize
        text: Qt.formatDateTime(Services.Time.barNow, "ddd d MMM")
        color: Theme.textSecondary
        font.weight: Font.Medium
    }

    UiText {
        font.pixelSize: Theme.barFontSize
        text: Qt.formatDateTime(Services.Time.barNow, "HH:mm")
        font.weight: Font.DemiBold
        tabular: true
    }

    UiText {
        font.pixelSize: Theme.barFontSize
        visible: !Services.Time.barZone.local
        text: Services.Time.barZone.city
        color: Theme.textSecondary
        font.weight: Font.Medium
    }
}
