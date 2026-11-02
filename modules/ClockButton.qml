// Date and time in the bar center. Click: calendar (Task 21).
import QtQuick
import qs
import qs.components
import qs.services as Services

BarButton {
    padding: 11
    spacing: 8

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
