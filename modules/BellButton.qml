// Notification bell with the unread count; crossed out under Do Not
// Disturb. Left click opens the notification center, right click toggles
// Do Not Disturb.
import QtQuick
import qs
import qs.components
import qs.services as Services

BarButton {
    id: root

    readonly property int unread: Services.Notifications.unread

    padding: Theme.px(7)
    acceptedButtons: Qt.LeftButton | Qt.RightButton
    active: Services.Notifications.centerOpen
    accessibleName: "Notifications"
    Accessible.description: unread > 0 ? unread + " unread" : ""
    // mouse is null for an accessibility press: a left click.
    onClicked: mouse => {
        if (mouse && mouse.button === Qt.RightButton)
            Services.Notifications.dnd = !Services.Notifications.dnd;
        else if (Services.Notifications.centerOpen)
            Services.Notifications.closeCenter();
        else
            Services.Notifications.openCenter();
    }

    Icon {
        size: Theme.barIconSize
        name: Services.Notifications.dnd ? "bell-off" : "bell"
        color: Services.Notifications.dnd ? Theme.textSecondary : Theme.text
    }

    Rectangle {
        visible: root.unread > 0 && !Services.Notifications.dnd
        parent: root
        x: root.width - width - 2
        y: 2
        width: Math.max(17, count.implicitWidth + 8)
        height: Theme.px(17)
        radius: 8.5 * Theme.uiScale
        color: Theme.accent

        UiText {
            id: count
            anchors.centerIn: parent
            text: root.unread > 99 ? "99+" : String(root.unread)
            color: Theme.accentText
            font.pixelSize: Theme.px(11)
            font.weight: Font.Bold
            tabular: true
        }
    }
}
