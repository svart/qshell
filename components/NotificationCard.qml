// One notification as a macOS-style banner: app icon (or the app's image
// with a small app-icon badge), bold title, age, body; on hover a close
// button, action buttons and the reply field appear.
// Click runs the default action; middle click or x dismisses; right click
// hides the popup (the notification stays in the center). The popup timer
// pauses while hovered or while typing a reply.
pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Services.Notifications
import Quickshell.Widgets
import qs
import qs.services as Services
import "../lib/notify.js" as Notify

Item {
    id: root

    required property Notification notification
    // Arrival time, ms; reset when the app replaces the content.
    property real received: Date.now()

    // The popup's time is up (or the user hid it with a right click).
    signal timedOut

    readonly property int timeout: Notify.popupTimeout(notification.expireTimeout, notification.urgency, Theme.notificationTimeouts)
    readonly property var defaultAction: Notify.defaultAction(notification.actions)
    readonly property string appIcon: {
        const name = notification.appIcon || (DesktopEntries.byId(notification.desktopEntry)?.icon ?? "") || (DesktopEntries.heuristicLookup(notification.appName)?.icon ?? "");
        return Notify.iconUrl(name) || (name !== "" ? Quickshell.iconPath(name, true) : "");
    }
    readonly property string image: Notify.iconUrl(notification.image)
    readonly property bool hovered: hover.hovered
    readonly property bool expanded: hovered || reply.activeFocus
    // Rounded card area: the popup window blurs behind it and takes input in it.
    readonly property QtObject region: Region {
        item: root
        radius: Theme.notificationRadius
    }
    property real now: Date.now()
    // Set briefly to restart the timer when the app replaces the content.
    property bool restarting: false

    function restartTimer() {
        restarting = true;
        Qt.callLater(() => root.restarting = false);
    }

    implicitHeight: content.implicitHeight + 2 * Theme.notificationPadding

    Timer {
        interval: root.timeout
        running: root.timeout > 0 && !root.hovered && !reply.activeFocus && !root.restarting
        onTriggered: root.timedOut()
    }

    Timer {
        interval: 30000
        running: true
        repeat: true
        onTriggered: root.now = Date.now()
    }

    Connections {
        target: root.notification

        function onSummaryChanged() {
            root.received = Date.now();
            root.restartTimer();
        }

        function onBodyChanged() {
            root.received = Date.now();
            root.restartTimer();
        }
    }

    HoverHandler {
        id: hover
    }

    Rectangle {
        anchors.fill: parent
        radius: Theme.notificationRadius
        color: Theme.notificationBackground
        border.width: 1
        border.color: root.notification.urgency === NotificationUrgency.Critical ? Theme.notificationCritical : Theme.notificationBorder
    }

    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.LeftButton | Qt.MiddleButton | Qt.RightButton
        cursorShape: root.defaultAction ? Qt.PointingHandCursor : Qt.ArrowCursor
        onClicked: mouse => {
            if (mouse.button === Qt.MiddleButton)
                Services.Notifications.dismiss(root.notification);
            else if (mouse.button === Qt.RightButton)
                root.timedOut();
            else if (root.defaultAction)
                Services.Notifications.invoke(root.notification, root.defaultAction);
        }
    }

    component Label: Text {
        color: Theme.notificationText
        font.family: Theme.uiFontFamily
        font.pixelSize: Theme.notificationBodySize
        wrapMode: Text.Wrap
        elide: Text.ElideRight
        textFormat: Text.PlainText
    }

    component Button: Rectangle {
        id: button

        property alias text: label.text
        signal clicked

        implicitWidth: label.implicitWidth + 24
        implicitHeight: label.implicitHeight + 10
        radius: 8
        color: area.containsMouse ? Theme.notificationButtonHover : Theme.notificationButton

        Label {
            id: label
            anchors.centerIn: parent
            wrapMode: Text.NoWrap
            font.pixelSize: Theme.notificationSmallSize
            font.weight: Font.Medium
        }

        MouseArea {
            id: area
            anchors.fill: parent
            hoverEnabled: true
            onClicked: button.clicked()
        }
    }

    RowLayout {
        id: content

        x: Theme.notificationPadding
        y: Theme.notificationPadding
        width: parent.width - 2 * Theme.notificationPadding
        spacing: 10

        // App icon, or the notification's image (e.g. a contact photo) with
        // the app icon as a badge, as macOS Messages does.
        Item {
            Layout.alignment: Qt.AlignTop
            implicitWidth: Theme.notificationIconSize
            implicitHeight: Theme.notificationIconSize

            ClippingRectangle {
                visible: root.image !== ""
                anchors.fill: parent
                radius: width / 2
                color: "transparent"

                Image {
                    anchors.fill: parent
                    source: root.image
                    sourceSize.width: Theme.notificationIconSize * 2
                    sourceSize.height: Theme.notificationIconSize * 2
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                }
            }

            IconImage {
                visible: root.image === ""
                anchors.fill: parent
                source: root.appIcon || Quickshell.iconPath("dialog-information", true)
            }

            IconImage {
                visible: root.image !== "" && root.appIcon !== ""
                x: parent.width - width + 4
                y: parent.height - height + 4
                implicitSize: Theme.notificationBadgeSize
                source: root.appIcon
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 2

            RowLayout {
                Layout.fillWidth: true
                spacing: 6

                Label {
                    Layout.fillWidth: true
                    text: root.notification.summary || root.notification.appName
                    font.weight: Font.DemiBold
                    font.pixelSize: Theme.notificationSummarySize
                    wrapMode: Text.NoWrap
                }

                Label {
                    visible: !root.hovered
                    text: Notify.relativeTime(root.received, root.now)
                    color: Theme.notificationSecondary
                    font.pixelSize: Theme.notificationSmallSize
                    wrapMode: Text.NoWrap
                }

                // Close button, in place of the age while hovered.
                Rectangle {
                    visible: root.hovered
                    implicitWidth: 18
                    implicitHeight: 18
                    radius: 9
                    color: closeArea.containsMouse ? Theme.notificationButtonHover : Theme.notificationButton

                    Label {
                        anchors.centerIn: parent
                        text: "✕"
                        color: Theme.notificationSecondary
                        font.pixelSize: 10
                        wrapMode: Text.NoWrap
                    }

                    MouseArea {
                        id: closeArea
                        anchors.fill: parent
                        hoverEnabled: true
                        onClicked: Services.Notifications.dismiss(root.notification)
                    }
                }
            }

            Label {
                Layout.fillWidth: true
                visible: text !== "" && root.notification.summary !== ""
                text: Notify.sanitizeBody(root.notification.body)
                textFormat: Text.StyledText
                linkColor: Theme.notificationLink
                maximumLineCount: Theme.notificationBodyLines
                onLinkActivated: link => Qt.openUrlExternally(link)
            }

            Flow {
                Layout.fillWidth: true
                Layout.topMargin: 6
                visible: root.expanded && actionRepeater.count > 0
                spacing: 6

                Repeater {
                    id: actionRepeater
                    model: Notify.buttonActions(root.notification.actions)

                    Button {
                        required property NotificationAction modelData
                        text: modelData.text
                        onClicked: Services.Notifications.invoke(root.notification, modelData)
                    }
                }
            }

            // Inline reply (e.g. Telegram). Enter sends; the popup then hides.
            RowLayout {
                Layout.fillWidth: true
                Layout.topMargin: 6
                visible: root.expanded && root.notification.hasInlineReply
                spacing: 6

                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: reply.implicitHeight + 12
                    radius: 8
                    color: Theme.notificationField
                    border.width: 1
                    border.color: reply.activeFocus ? Theme.notificationLink : Theme.notificationBorder

                    TextInput {
                        id: reply

                        function send() {
                            if (text.trim() === "")
                                return;
                            root.notification.sendInlineReply(text);
                            text = "";
                            root.timedOut();
                        }

                        anchors.verticalCenter: parent.verticalCenter
                        x: 10
                        width: parent.width - 20
                        color: Theme.notificationText
                        selectionColor: Theme.notificationLink
                        font.family: Theme.uiFontFamily
                        font.pixelSize: Theme.notificationBodySize
                        clip: true
                        onAccepted: send()
                        Keys.onEscapePressed: focus = false

                        Label {
                            visible: reply.text === ""
                            text: root.notification.inlineReplyPlaceholder || "Reply"
                            color: Theme.notificationSecondary
                            wrapMode: Text.NoWrap
                        }
                    }
                }

                Button {
                    text: "Send"
                    onClicked: reply.send()
                }
            }
        }
    }
}
