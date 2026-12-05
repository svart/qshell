// Launcher: the layer window for modules/LauncherCard.qml on the focused
// screen. The card sits in the upper third, its top edge fixed; niri blurs
// behind it; a press outside it closes. State: services/Launcher.qml.
pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Wayland
import qs
import qs.components
import qs.services as Services

FocusedPanelWindow {
    id: root

    readonly property bool open: Services.Launcher.open

    // The focused screen when it opens (FocusedPanelWindow).
    visible: open
    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "qshell-launcher"
    WlrLayershell.keyboardFocus: open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    color: "transparent"
    BackgroundEffect.blurRegion: Region {
        item: card
        radius: Theme.launcherRadius
    }

    // A press outside the card closes.
    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.AllButtons
        onPressed: Services.Launcher.hide()
    }

    LauncherCard {
        id: card

        open: root.open
        width: Math.min(Theme.launcherWidth, root.width - 2 * Theme.panelEdgeMargin)
        height: Math.min(implicitHeight, root.height - y - Theme.panelEdgeMargin)
        x: Math.round((root.width - width) / 2)
        y: Math.round(root.height * Theme.launcherTop)
    }
}
