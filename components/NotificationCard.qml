// One notification as a macOS-style banner: app icon (or the app's image
// with a small app-icon badge), bold title, age, body; on hover a close
// button, action buttons and the reply field appear.
// Click focuses the app's window (if it has one) and runs the default
// action (if any); middle click or x dismisses. As a popup:
// right click hides it (the notification stays in the center), and it
// times out (paused while hovered or while typing a reply). In the center
// (inCenter) there is no timer. A sideways swipe (touchpad scroll, tilt
// wheel or mouse drag) far enough moves the card out and emits swiped();
// the popup list and the center both dismiss on it.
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
    // Shown in the notification center: no timer, no own background blur.
    property bool inCenter: false
    // A restored history entry instead of a live notification (read-only).
    property var archived: null
    // Arrival time, ms; reset when the app replaces the content.
    property real received: Date.now()

    // The popup's time is up (or the user hid it with a right click).
    signal timedOut
    // Swiped out sideways; the card is already off and transparent.
    signal swiped

    // What the card shows: a copy, refreshed on every change signal. The
    // notification object can vanish while the card is still on screen.
    property var view: Notify.snapshot(null)
    property string appIcon: ""
    readonly property int timeout: Notify.popupTimeout(view.expireTimeout, view.urgency, Theme.notificationTimeouts)
    readonly property var defaultAction: Notify.defaultAction(view.actions)
    // niri window of the sending app, or -1.
    readonly property int appWindow: Notify.appWindow(view, Object.values(Services.Niri.state.windows))
    readonly property bool clickable: defaultAction !== null || appWindow >= 0
    readonly property string image: Notify.iconUrl(view.image)
    readonly property bool hovered: hover.hovered
    readonly property bool expanded: hovered || reply.activeFocus
    // Rounded card area, moving with a swipe: the popup window blurs behind it.
    readonly property QtObject region: Region {
        item: body
        radius: Theme.notificationRadius
    }
    // The same area where the card rests: the popup window takes input in it.
    // It stays put during a swipe, so the card does not slide out from under
    // a still pointer, which would end a touchpad swipe halfway.
    readonly property QtObject inputRegion: Region {
        item: root
        radius: Theme.notificationRadius
    }
    property real now: Date.now()
    // Set briefly to restart the timer when the app replaces the content.
    property bool restarting: false
    // Sideways offset of the card while swiped, px.
    property real swipeX: 0

    function refresh() {
        if (archived) {
            view = Object.assign(Notify.snapshot(null), {
                summary: archived.summary,
                body: archived.body,
                appName: archived.appName,
                image: archived.image,
                urgency: archived.urgency,
                appIcon: archived.appIcon
            });
            appIcon = archived.appIcon;
            return;
        }
        if (!notification)
            return;
        view = Notify.snapshot(notification);
        appIcon = Services.Notifications.iconFor(notification);
    }

    // A click on the card. Also for an archived entry (focus only).
    function activate() {
        if (clickable)
            Services.Notifications.activate(notification, defaultAction?.action ?? null, appWindow);
    }

    // Runs an action (snapshot entry) if the notification still exists.
    function run(entry) {
        if (notification)
            Services.Notifications.invoke(notification, entry.action);
    }

    function dismiss() {
        if (notification)
            Services.Notifications.dismiss(notification);
        else if (archived)
            Services.Notifications.removeArchived(archived.key);
    }

    // Gesture over: move the card out, or back in place.
    function endSwipe() {
        const out = Notify.swipeOutcome(swipeX, width, Theme.notificationSwipeFraction);
        settle.leaving = out !== 0;
        settle.to = out * width;
        settle.restart();
    }

    function wheelSwipe(event) {
        if (settle.leaving)
            return;
        const dx = Notify.swipeDelta(event.pixelDelta.x, event.angleDelta.x);
        const dy = Notify.swipeDelta(event.pixelDelta.y, event.angleDelta.y);
        // A mostly vertical scroll belongs to the center's list.
        if (!wheelEnd.running && Math.abs(dx) <= Math.abs(dy))
            return;
        settle.stop();
        swipeX += dx;
        wheelEnd.restart();
    }

    function restartTimer() {
        restarting = true;
        Qt.callLater(() => root.restarting = false);
    }

    implicitHeight: content.implicitHeight + 2 * Theme.notificationPadding
    Component.onCompleted: refresh()

    Timer {
        interval: root.timeout
        running: !root.inCenter && root.timeout > 0 && !root.hovered && !reply.activeFocus && !root.restarting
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
            root.refresh();
            root.received = Date.now();
            root.restartTimer();
        }

        function onBodyChanged() {
            root.refresh();
            root.received = Date.now();
            root.restartTimer();
        }

        function onAppNameChanged() {
            root.refresh();
        }

        function onAppIconChanged() {
            root.refresh();
        }

        function onImageChanged() {
            root.refresh();
        }

        function onUrgencyChanged() {
            root.refresh();
        }

        function onActionsChanged() {
            root.refresh();
        }

        function onHasInlineReplyChanged() {
            root.refresh();
        }

        function onExpireTimeoutChanged() {
            root.refresh();
        }
    }

    HoverHandler {
        id: hover
    }

    // Touchpad two-finger scroll and tilt wheel. Not blocking, so vertical
    // scrolling still reaches the center's list.
    WheelHandler {
        orientation: Qt.Horizontal
        blocking: false
        acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
        onWheel: event => root.wheelSwipe(event)
    }

    // A scroll gesture has no release: it ends after a short pause.
    Timer {
        id: wheelEnd
        interval: Theme.notificationSwipeIdle
        onTriggered: root.endSwipe()
    }

    NumberAnimation {
        id: settle

        // Moving out: emit swiped() at the end.
        property bool leaving: false

        target: root
        property: "swipeX"
        duration: Theme.notificationAnimation
        easing.type: Easing.OutCubic
        onFinished: {
            if (leaving)
                root.swiped();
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
        radius: Theme.px(8)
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
            Accessible.role: Accessible.Button
            Accessible.name: label.text
            Accessible.onPressAction: button.clicked()
        }
    }

    // Everything visible; moves and fades with the swipe.
    Item {
        id: body

        width: root.width
        height: root.height
        x: root.swipeX
        opacity: Math.max(0, 1 - Math.abs(root.swipeX) / Math.max(1, root.width))

        Rectangle {
            anchors.fill: parent
            radius: Theme.notificationRadius
            color: root.inCenter ? Theme.notificationCenterCard : Theme.notificationBackground
            border.width: 1
            border.color: root.view.urgency === NotificationUrgency.Critical ? Theme.notificationCritical : Theme.notificationBorder
        }

        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.LeftButton | Qt.MiddleButton | Qt.RightButton
            cursorShape: root.clickable ? Qt.PointingHandCursor : Qt.ArrowCursor
            // The whole card; its press runs the default action.
            Accessible.role: Accessible.Button
            Accessible.name: root.view.summary || root.view.appName
            Accessible.description: Notify.sanitizeBody(root.view.body)
            Accessible.onPressAction: root.activate()
            onClicked: mouse => {
                if (mouse.button === Qt.MiddleButton)
                    root.dismiss();
                else if (mouse.button === Qt.RightButton && !root.inCenter)
                    root.timedOut();
                else
                    root.activate();
            }

            // Mouse drag sideways. Here (not on root) so it sees the press
            // before this area takes it; past the drag threshold it takes the
            // grab, so no click follows. Buttons and the reply field keep
            // their own presses.
            DragHandler {
                target: null
                yAxis.enabled: false
                enabled: !settle.leaving
                onActiveTranslationChanged: {
                    if (active)
                        root.swipeX = activeTranslation.x;
                }
                onActiveChanged: {
                    if (active)
                        settle.stop();
                    else
                        root.endSwipe();
                }
            }
        }

        RowLayout {
            id: content

            x: Theme.notificationPadding
            y: Theme.notificationPadding
            width: parent.width - 2 * Theme.notificationPadding
            spacing: Theme.px(10)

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
                spacing: Theme.px(2)

                RowLayout {
                    Layout.fillWidth: true
                    spacing: Theme.px(6)

                    Label {
                        Layout.fillWidth: true
                        text: root.view.summary || root.view.appName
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
                        implicitWidth: Theme.px(18)
                        implicitHeight: Theme.px(18)
                        radius: Theme.px(9)
                        color: closeArea.containsMouse ? Theme.notificationButtonHover : Theme.notificationButton

                        Label {
                            anchors.centerIn: parent
                            text: "✕"
                            color: Theme.notificationSecondary
                            font.pixelSize: Theme.px(10)
                            wrapMode: Text.NoWrap
                        }

                        MouseArea {
                            id: closeArea
                            anchors.fill: parent
                            hoverEnabled: true
                            onClicked: root.dismiss()
                            Accessible.role: Accessible.Button
                            Accessible.name: "Dismiss"
                            Accessible.onPressAction: root.dismiss()
                        }
                    }
                }

                Label {
                    Layout.fillWidth: true
                    visible: text !== "" && root.view.summary !== ""
                    text: Notify.sanitizeBody(root.view.body)
                    textFormat: Text.StyledText
                    linkColor: Theme.notificationLink
                    maximumLineCount: Theme.notificationBodyLines
                    onLinkActivated: link => Qt.openUrlExternally(link)
                }

                Flow {
                    Layout.fillWidth: true
                    Layout.topMargin: Theme.px(6)
                    visible: root.expanded && actionRepeater.count > 0
                    spacing: Theme.px(6)

                    Repeater {
                        id: actionRepeater
                        model: Notify.buttonActions(root.view.actions)

                        Button {
                            required property var modelData
                            text: modelData.text
                            onClicked: root.run(modelData)
                        }
                    }
                }

                // Inline reply (e.g. Telegram). Enter sends; the popup then hides.
                RowLayout {
                    Layout.fillWidth: true
                    Layout.topMargin: Theme.px(6)
                    visible: root.expanded && root.view.hasInlineReply
                    spacing: Theme.px(6)

                    Rectangle {
                        Layout.fillWidth: true
                        implicitHeight: reply.implicitHeight + 12
                        radius: Theme.px(8)
                        color: Theme.notificationField
                        border.width: 1
                        border.color: reply.activeFocus ? Theme.notificationLink : Theme.notificationBorder

                        TextInput {
                            id: reply

                            function send() {
                                if (text.trim() === "" || !root.notification)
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
                                text: root.view.inlineReplyPlaceholder || "Reply"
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
}
