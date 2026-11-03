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

    // Each card's rounded regions: where it is (blur) and where it rests
    // (input mask).
    property var regions: []
    property var inputRegions: []
    // Keyboard allowed: set a moment after the window maps, cleared on hide.
    property bool keyboardReady: false

    onVisibleChanged: if (!visible)
        keyboardReady = false

    // One laptop screen today; with more outputs this should follow focus.
    screen: Quickshell.screens[0]
    visible: Services.Notifications.popups.count > 0
    // Full height, so the window never resizes when a card grows on hover
    // or the OSD shows. Only the cards take input and blur.
    anchors {
        top: true
        bottom: true
        right: true
    }
    // The linter cannot resolve Margins through Quickshell's _Window module
    // (as PopupAnchor in Tooltip.qml); top/right exist at runtime.
    // qmllint disable missing-property
    margins {
        top: Theme.notificationMargin
        right: Theme.notificationMargin
    }
    // qmllint enable missing-property
    // Zone 0: below the bar's zone, never pushes windows.
    exclusiveZone: 0
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "qshell-notifications"
    // niri focuses an on-demand layer surface when it maps, so the window
    // maps with no keyboard and becomes on-demand once it is on screen; then
    // only a click (reply field) takes focus. Never stolen on arrival.
    WlrLayershell.keyboardFocus: keyboardReady ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
    color: "transparent"
    // Room for a card swiped to the left to slide out and fade without
    // being cut at the window edge; the empty part takes no input.
    implicitWidth: 2 * Theme.notificationWidth
    mask: Region {
        regions: root.inputRegions
    }
    BackgroundEffect.blurRegion: Region {
        regions: root.regions
    }

    // Long enough for the first frame to reach niri, so the switch to
    // on-demand is a change on a mapped surface, not part of the map.
    Timer {
        interval: 300
        running: root.visible && !root.keyboardReady
        onTriggered: root.keyboardReady = true
    }

    ListView {
        id: list

        anchors.top: parent.top
        // Below the on-screen display while it shows (same corner).
        anchors.topMargin: Features.osd && Services.Osd.shown ? Theme.osdHeight + Theme.notificationSpacing : 0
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
            // Swiped away: dismissed, as with ×; not kept in the center.
            onSwiped: dismiss()
            Component.onCompleted: {
                root.regions = root.regions.concat([region]);
                root.inputRegions = root.inputRegions.concat([inputRegion]);
            }
            Component.onDestruction: {
                root.regions = root.regions.filter(r => r !== region);
                root.inputRegions = root.inputRegions.filter(r => r !== inputRegion);
            }
        }
    }
}
