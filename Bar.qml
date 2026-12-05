// The bar on one screen: one full-width frosted strip along the top edge.
// Left: workspace groups; center: clock; right: tray, layout, automation,
// AI agents, Internet IP, system values, status, notifications.
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import qs
import qs.components
import qs.modules
import qs.services as Services

PanelWindow {
    id: bar

    anchors {
        top: true
        left: true
        right: true
    }
    implicitHeight: Theme.barHeight
    color: "transparent"
    WlrLayershell.namespace: "qshell-bar"
    BackgroundEffect.blurRegion: Region {
        item: background
    }

    // Keep awake (control center tile): the bar is always visible, so its
    // surface can hold the idle inhibitor.
    IdleInhibitor {
        window: bar
        enabled: Services.KeepAwake.on
    }

    // The open hanging dropdown of a button on this bar, or null.
    readonly property var dropdown: {
        const d = Menus.current;
        return d && d.hanging === true && d.visible && d.barWindow === bar ? d : null;
    }

    Rectangle {
        id: background
        anchors.fill: parent
        color: Theme.glassBar

        // A hairline along the bottom edge, left out under a dropdown's tab.
        Rectangle {
            anchors.left: parent.left
            anchors.bottom: parent.bottom
            width: bar.dropdown ? tab.gapStart : parent.width
            height: 1
            color: Theme.glassBorder
        }

        Rectangle {
            visible: bar.dropdown !== null
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            width: parent.width - tab.gapEnd
            height: 1
            color: Theme.glassBorder
        }
    }

    DropdownTab {
        id: tab
        dropdown: bar.dropdown
    }

    Workspaces {
        id: workspaces
        anchors.left: parent.left
        anchors.leftMargin: Theme.px(4)
        anchors.verticalCenter: parent.verticalCenter
        screen: bar.screen
    }

    // Centered; on a narrow screen moved left so the right part does not
    // cover it, but never over the workspaces.
    ClockButton {
        anchors.verticalCenter: parent.verticalCenter
        x: Math.max(workspaces.x + workspaces.width + Theme.barClockGap, Math.min((bar.width - width) / 2, rightPart.x - width - Theme.barClockGap))
    }

    RowLayout {
        id: rightPart
        anchors.right: parent.right
        anchors.rightMargin: Theme.px(4)
        anchors.verticalCenter: parent.verticalCenter
        spacing: Theme.px(4)

        Tray {}

        Rectangle {
            Layout.preferredWidth: 1
            Layout.preferredHeight: Theme.px(16)
            color: Theme.divider
        }

        LayoutPill {
            Layout.leftMargin: Theme.px(4)
            Layout.rightMargin: Theme.px(2)
        }

        AutomationIndicator {}

        Loader {
            active: Config.ready && Config.values.widgets.agents.enabled
            sourceComponent: AgentsButton {}
        }

        Loader {
            active: Services.InternetIp.enabled
            sourceComponent: InternetIpButton {}
        }

        Rectangle {
            Layout.preferredWidth: 1
            Layout.preferredHeight: Theme.px(16)
            color: Theme.divider
        }

        SystemValues {}

        Rectangle {
            Layout.preferredWidth: 1
            Layout.preferredHeight: Theme.px(16)
            color: Theme.divider
        }

        StatusButton {}

        Loader {
            active: Features.notifications
            visible: active
            Layout.alignment: Qt.AlignVCenter
            sourceComponent: BellButton {}
        }
    }

    // Sees every press on the bar first: closes an open menu or dropdown
    // (the compositor does not, since the bar is our own surface), then lets
    // the press continue.
    MouseArea {
        anchors.fill: parent
        z: 1
        acceptedButtons: Qt.AllButtons
        onPressed: mouse => {
            Menus.press();
            mouse.accepted = false;
        }
    }
}
