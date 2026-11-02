// Notification popups, stacked at the top right under the bar. Cards slide
// in from the right; the compositor blurs behind each card, and only the
// cards take clicks (the gaps between them pass through).
pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Wayland
import qs
import qs.components
import qs.services as Services

PanelWindow {
    id: root

    // Each card's rounded region; drives blur and the input mask.
    property var regions: []

    // One laptop screen today; with more outputs this should follow focus.
    screen: Quickshell.screens[0]
    visible: Services.Notifications.popups.count > 0
    anchors {
        top: true
        right: true
    }
    // The linter cannot resolve Margins through Quickshell's _Window module
    // (as PopupAnchor in Tooltip.qml); top/right exist at runtime.
    // qmllint disable missing-property
    margins {
        // Below the on-screen display while it shows (same corner).
        top: Theme.notificationMargin + (Features.osd && Services.Osd.shown ? Theme.osdHeight + Theme.notificationSpacing : 0)
        right: Theme.notificationMargin
    }
    // qmllint enable missing-property
    // Zone 0: below the bar's zone, never pushes windows.
    exclusiveZone: 0
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "qshell-notifications"
    // Keyboard only after a click (reply field), never stolen on arrival.
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand
    color: "transparent"
    // Room for a card swiped to the left to slide out and fade without
    // being cut at the window edge; the empty part takes no input.
    implicitWidth: 2 * Theme.notificationWidth
    implicitHeight: Math.max(1, list.contentHeight)
    mask: Region {
        regions: root.regions
    }
    BackgroundEffect.blurRegion: Region {
        regions: root.regions
    }

    ListView {
        id: list

        anchors.top: parent.top
        anchors.bottom: parent.bottom
        anchors.right: parent.right
        width: Theme.notificationWidth
        interactive: false
        spacing: Theme.notificationSpacing
        model: Services.Notifications.popups

        add: Transition {
            NumberAnimation {
                property: "x"
                from: list.width
                to: 0
                duration: Theme.notificationAnimation
                easing.type: Easing.OutCubic
            }
            NumberAnimation {
                property: "opacity"
                from: 0
                to: 1
                duration: Theme.notificationAnimation
            }
        }
        remove: Transition {
            NumberAnimation {
                property: "x"
                to: list.width
                duration: Theme.notificationAnimation
                easing.type: Easing.InCubic
            }
            NumberAnimation {
                property: "opacity"
                to: 0
                duration: Theme.notificationAnimation
            }
        }
        displaced: Transition {
            NumberAnimation {
                property: "y"
                duration: Theme.notificationAnimation
                easing.type: Easing.OutCubic
            }
        }

        delegate: NotificationCard {
            required property int nid

            width: list.width
            notification: Services.Notifications.byId[nid]
            received: Services.Notifications.times[nid] ?? Date.now()
            onTimedOut: Services.Notifications.hidePopup(nid)
            // Swiped away: hidden like a timeout, kept in the center.
            onSwiped: Services.Notifications.hidePopup(nid)
            Component.onCompleted: root.regions = root.regions.concat([region])
            Component.onDestruction: root.regions = root.regions.filter(r => r !== region)
        }
    }
}
