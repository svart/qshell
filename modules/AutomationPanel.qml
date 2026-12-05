// Nested desktops and recent session input. Closing a desktop is scoped to
// its host window; disabling session input remains the user's niri shortcut.
pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qs
import qs.components
import qs.services as Services

Dropdown {
    id: root

    property var pending: null
    panelWidth: Theme.agentsPanelWidth
    spacing: Theme.px(10)
    modal: pending !== null
    onModalCancelled: pending = null
    onVisibleChanged: {
        Services.Automation.inspect = visible;
        if (!visible)
            pending = null;
    }

    component Action: Button {
        id: action
        property bool danger: false
        implicitHeight: Theme.agentsKillButtonSize
        implicitWidth: Math.max(Theme.agentsKillButtonSize, label.implicitWidth + 24)
        hoverEnabled: true
        contentItem: UiText {
            id: label
            text: action.text
            color: action.danger ? Theme.critical : Theme.text
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
            font.pixelSize: Theme.panelSmallSize
        }
        background: Rectangle {
            radius: Theme.px(8)
            color: action.down ? Theme.pressed : action.hovered ? Theme.hover : Theme.tile
        }
    }

    UiText {
        Layout.fillWidth: true
        text: "Automation"
        font.pixelSize: Theme.panelTextSize
        font.weight: Font.DemiBold
    }

    UiText {
        Layout.fillWidth: true
        text: Services.Automation.forbidden
            ? "Enable desktop automation — Super+Shift+Esc"
            : "Disable desktop automation — Super+Shift+Esc"
        font.pixelSize: Theme.panelSmallSize
        wrapMode: Text.Wrap
    }

    UiText {
        visible: Services.Automation.sessionActive
        Layout.fillWidth: true
        text: "Recent input on this desktop. Disable desktop automation to block further input; nested desktops keep running."
        color: Theme.textSecondary
        font.pixelSize: Theme.panelSmallSize
        wrapMode: Text.Wrap
    }

    UiText {
        visible: Services.Automation.desktops.length === 0
        text: "No nested desktops running"
        color: Theme.textSecondary
        font.pixelSize: Theme.panelSmallSize
    }

    Repeater {
        // Keep buttons alive across host events and description refreshes.
        model: Services.Automation.desktops.length
        Rectangle {
            id: desktop
            required property int index
            readonly property var entry: Services.Automation.desktops[index] ?? { id: 0, pid: 0, title: "" }
            Layout.fillWidth: true
            implicitHeight: details.implicitHeight + 24
            radius: Theme.px(14)
            color: Theme.tile

            RowLayout {
                anchors.fill: parent
                anchors.margins: Theme.px(12)
                spacing: Theme.px(10)
                ColumnLayout {
                    id: details
                    Layout.fillWidth: true
                    spacing: Theme.px(3)
                    UiText {
                        Layout.fillWidth: true
                        text: desktop.entry.title + " · " + desktop.entry.pid
                        textFormat: Text.PlainText
                        font.pixelSize: Theme.panelTextSize
                        font.weight: Font.Medium
                        elide: Text.ElideRight
                    }
                    UiText {
                        Layout.fillWidth: true
                        text: Services.Automation.descriptions[desktop.entry.pid] || "No app description available"
                        textFormat: Text.PlainText
                        color: Theme.textSecondary
                        font.pixelSize: Theme.panelSmallSize
                        wrapMode: Text.Wrap
                        maximumLineCount: 3
                        elide: Text.ElideRight
                    }
                }
                MouseArea {
                    id: closeButton
                    implicitWidth: Theme.agentsKillButtonSize
                    implicitHeight: Theme.agentsKillButtonSize
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    enabled: root.pending === null
                    Accessible.role: Accessible.Button
                    Accessible.name: "Close " + desktop.entry.title + " " + desktop.entry.pid
                    Accessible.onPressAction: closeButton.clicked(null)
                    onClicked: root.pending = Object.assign({}, desktop.entry)

                    Rectangle {
                        anchors.fill: parent
                        radius: width / 2
                        color: closeButton.pressed ? Theme.pressed : closeButton.containsMouse ? Theme.hover : "transparent"
                    }

                    Icon {
                        anchors.centerIn: parent
                        name: "x"
                        size: Theme.agentsKillIconSize
                        color: closeButton.containsMouse ? Theme.critical : Theme.textSecondary
                    }
                }
            }
        }
    }

    Rectangle {
        visible: root.pending !== null
        Layout.fillWidth: true
        implicitHeight: confirmation.implicitHeight + 24
        radius: Theme.px(14)
        color: Theme.agentsConfirmCard
        border.width: 1
        border.color: Theme.glassBorder
        ColumnLayout {
            id: confirmation
            x: 12
            y: 12
            width: parent.width - 24
            spacing: Theme.px(10)
            UiText {
                Layout.fillWidth: true
                text: root.pending ? "Close " + root.pending.title + " (" + root.pending.pid + ")? Apps inside will close; unsaved work may be lost." : ""
                textFormat: Text.PlainText
                wrapMode: Text.Wrap
                font.pixelSize: Theme.panelSmallSize
            }
            RowLayout {
                Layout.alignment: Qt.AlignRight
                spacing: Theme.px(8)
                Action {
                    text: "Cancel"
                    onClicked: root.pending = null
                }
                Action {
                    text: "Close desktop"
                    danger: true
                    onClicked: {
                        Services.Automation.closeDesktop(root.pending);
                        root.pending = null;
                    }
                }
            }
        }
    }
}
