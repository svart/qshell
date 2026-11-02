// Date and time in the bar center. Click opens the calendar.
import QtQuick
import qs
import qs.components
import qs.services as Services

BarButton {
    id: root

    padding: 11
    spacing: 8
    active: calendar.visible
    onClicked: Menus.toggle(calendar)

    CalendarPanel {
        id: calendar
        anchorItem: root
    }

    UiText {
        text: Qt.formatDateTime(Services.Time.now, "ddd d MMM")
        color: Theme.textSecondary
        font.weight: Font.Medium
    }

    UiText {
        text: Qt.formatDateTime(Services.Time.now, "HH:mm")
        font.weight: Font.DemiBold
        tabular: true
    }
}
