// Bar button for notifications: bell with the unread count, crossed-out
// bell under Do Not Disturb. Left click opens the center, right click
// toggles Do Not Disturb.
import QtQuick
import qs
import qs.components
import qs.services as Services

BarText {
    id: root

    readonly property int unread: Services.Notifications.unread

    text: Services.Notifications.dnd ? Theme.notificationBellOff : unread > 0 ? Theme.notificationBell + " " + unread : Theme.notificationBell
    color: unread > 0 && !Services.Notifications.dnd ? Theme.foreground : Theme.notificationBellIdle

    MouseArea {
        id: area
        anchors.fill: parent
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        hoverEnabled: true
        onClicked: mouse => {
            if (mouse.button === Qt.RightButton)
                Services.Notifications.dnd = !Services.Notifications.dnd;
            else if (Services.Notifications.centerOpen)
                Services.Notifications.closeCenter();
            else
                Services.Notifications.openCenter();
        }
    }

    Tooltip {
        target: root
        hovered: area.containsMouse && !Services.Notifications.centerOpen

        ThemedText {
            text: (Services.Notifications.dnd ? "Do Not Disturb is on\n" : "") + (root.unread === 1 ? "1 new notification" : root.unread + " new notifications")
        }
    }
}
