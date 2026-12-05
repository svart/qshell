// Window menu from a right click on an app icon in the workspace groups:
// niri actions for that window, with the user's niri shortcuts (from
// ~/work/dots/.config/niri/config.kdl). One menu per bar, re-anchored to
// the clicked icon.
pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Quickshell
import qs
import qs.components
import qs.services as Services

Dropdown {
    id: root

    // { id, appId, title } of the window, from lib/niri.js groups().
    property var window: null
    readonly property var entry: window ? DesktopEntries.heuristicLookup(window.appId) : null

    function run(name, takesId) {
        const id = window.id;
        dismiss();
        Services.Niri.windowAction(id, name, takesId);
    }

    panelWidth: Theme.windowMenuWidth
    // A context menu: floats as a card below the icon.
    hanging: false
    spacing: Theme.px(2)

    component Item_: MouseArea {
        id: item

        property string label: ""
        property string keys: ""
        property bool danger: false

        Layout.fillWidth: true
        implicitHeight: Theme.px(36)
        hoverEnabled: true

        Rectangle {
            anchors.fill: parent
            radius: Theme.px(8)
            color: item.pressed ? Theme.pressed : item.containsMouse ? Theme.hover : "transparent"
        }

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: Theme.px(10)
            anchors.rightMargin: Theme.px(10)

            UiText {
                Layout.fillWidth: true
                text: item.label
                color: item.danger ? Theme.critical : Theme.text
                font.pixelSize: Theme.panelTextSize
            }

            UiText {
                text: item.keys
                color: Theme.textSecondary
                font.pixelSize: Theme.panelSmallSize
            }
        }
    }

    component Divider: Rectangle {
        Layout.fillWidth: true
        Layout.topMargin: Theme.px(4)
        Layout.bottomMargin: Theme.px(4)
        implicitHeight: 1
        color: Theme.glassBorder
    }

    ColumnLayout {
        Layout.fillWidth: true
        Layout.leftMargin: Theme.px(10)
        Layout.bottomMargin: Theme.px(6)
        spacing: 1

        UiText {
            Layout.fillWidth: true
            text: root.entry?.name || root.window?.appId || ""
            font.pixelSize: Theme.panelTextSize
            font.weight: Font.Bold
            elide: Text.ElideRight
        }

        UiText {
            Layout.fillWidth: true
            text: root.window?.title ?? ""
            color: Theme.textSecondary
            font.pixelSize: Theme.panelSmallSize
            elide: Text.ElideRight
        }
    }

    Item_ {
        label: "Maximize column"
        keys: "Mod+F"
        onClicked: root.run("maximize-column", false)
    }

    Item_ {
        label: "Fullscreen"
        keys: "Mod+Shift+F"
        onClicked: root.run("fullscreen-window", true)
    }

    Item_ {
        label: "Float"
        keys: "Mod+V"
        onClicked: root.run("toggle-window-floating", true)
    }

    Item_ {
        label: "Center column"
        keys: "Mod+C"
        onClicked: root.run("center-column", false)
    }

    Item_ {
        label: "Tabbed column"
        keys: "Mod+W"
        onClicked: root.run("toggle-column-tabbed-display", false)
    }

    Divider {}

    Item_ {
        label: "Move to workspace above"
        keys: "Mod+Ctrl+I"
        onClicked: root.run("move-column-to-workspace-up", false)
    }

    Item_ {
        label: "Move to workspace below"
        keys: "Mod+Ctrl+U"
        onClicked: root.run("move-column-to-workspace-down", false)
    }

    Divider {}

    Item_ {
        label: "Close window"
        keys: "Mod+Q"
        danger: true
        onClicked: root.run("close-window", true)
    }
}
