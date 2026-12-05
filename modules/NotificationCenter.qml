// Notification center: a frosted sheet sliding in from the right edge,
// below the bar. Header with Do Not Disturb and "Clear all"; notifications
// grouped by app, newest group first. Closes on Escape, the bar button, or
// a click anywhere outside (a transparent full-screen layer catches it).
pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Widgets
import qs
import qs.components
import qs.services as Services

Scope {
    id: root

    readonly property bool open: Services.Notifications.centerOpen

    // Click outside closes. Below the sheet (Top vs Overlay) and over the
    // bar (exclusion ignored), so a click on the bar button also lands here.
    Variants {
        model: Quickshell.screens

        PanelWindow {
            required property var modelData

            screen: modelData
            visible: root.open
            anchors {
                top: true
                bottom: true
                left: true
                right: true
            }
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.layer: WlrLayer.Top
            WlrLayershell.namespace: "qshell-notification-center-backdrop"
            color: "transparent"

            MouseArea {
                anchors.fill: parent
                acceptedButtons: Qt.AllButtons
                onPressed: Services.Notifications.closeCenter()
            }
        }
    }

    FocusedPanelWindow {
        id: panel

        // The focused screen when it opens (FocusedPanelWindow).
        // Stays mapped while the sheet slides out.
        visible: root.open || sheet.x < Theme.notificationCenterWidth
        anchors {
            top: true
            bottom: true
            right: true
        }
        // The linter cannot resolve Margins (see NotificationPopups.qml).
        // qmllint disable missing-property
        margins {
            top: Theme.notificationMargin
            bottom: Theme.notificationMargin
            right: Theme.notificationMargin
        }
        // qmllint enable missing-property
        exclusiveZone: 0
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "qshell-notification-center"
        // Keyboard while open: Escape and the reply fields.
        WlrLayershell.keyboardFocus: root.open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
        color: "transparent"
        implicitWidth: Theme.notificationCenterWidth
        mask: Region {
            item: sheet
        }
        BackgroundEffect.blurRegion: Region {
            item: sheet
            radius: Theme.notificationRadius
        }

        Rectangle {
            id: sheet

            width: Theme.notificationCenterWidth
            height: parent.height
            x: root.open ? 0 : Theme.notificationCenterWidth
            radius: Theme.notificationRadius
            color: Theme.notificationBackground
            border.width: 1
            border.color: Theme.notificationBorder

            // Content inset from the sheet's edge.
            readonly property int inset: Theme.notificationPadding + 4
            // Side inset of everything in the column, which itself spans
            // the sheet up to the border (so a swiped card is clipped at
            // the sheet's edge, not at the inset).
            readonly property int sideInset: inset - border.width

            Behavior on x {
                NumberAnimation {
                    duration: Theme.notificationAnimation
                    easing.type: Easing.OutCubic
                }
            }

            Item {
                anchors.fill: parent
                focus: root.open
                Keys.onEscapePressed: Services.Notifications.closeCenter()
            }

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: sheet.inset
                anchors.leftMargin: sheet.border.width
                anchors.rightMargin: sheet.border.width
                spacing: Theme.px(12)

                RowLayout {
                    Layout.fillWidth: true
                    Layout.leftMargin: sheet.sideInset
                    Layout.rightMargin: sheet.sideInset
                    spacing: Theme.px(8)

                    Label {
                        Layout.fillWidth: true
                        text: "Notifications"
                        font.pixelSize: Theme.notificationCenterTitleSize
                        font.weight: Font.Bold
                    }

                    Pill {
                        text: "Do Not Disturb"
                        active: Services.Notifications.dnd
                        onClicked: Services.Notifications.dnd = !Services.Notifications.dnd
                    }

                    Pill {
                        visible: Services.Notifications.groups.length > 0
                        text: "Clear all"
                        onClicked: Services.Notifications.clearAll()
                    }
                }

                Label {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    visible: Services.Notifications.groups.length === 0
                    text: "No Notifications"
                    color: Theme.notificationSecondary
                    font.pixelSize: Theme.notificationSummarySize
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                }

                ListView {
                    id: list

                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    visible: count > 0
                    clip: true
                    spacing: Theme.px(16)
                    boundsBehavior: Flickable.StopAtBounds
                    model: Services.Notifications.groups

                    delegate: ColumnLayout {
                        id: group

                        required property var modelData

                        width: list.width
                        spacing: Theme.px(6)

                        // Group header: app icon, name, count, clear the group.
                        RowLayout {
                            Layout.fillWidth: true
                            Layout.leftMargin: sheet.sideInset
                            Layout.rightMargin: sheet.sideInset
                            spacing: Theme.px(6)

                            IconImage {
                                readonly property var first: group.modelData.items[0]
                                readonly property string icon: first.n ? Services.Notifications.iconFor(first.n) : first.entry.appIcon
                                visible: icon !== ""
                                implicitSize: 16
                                source: icon
                            }

                            Label {
                                Layout.fillWidth: true
                                text: (group.modelData.app || "Other") + (group.modelData.items.length > 1 ? "  ·  " + group.modelData.items.length : "")
                                color: Theme.notificationSecondary
                                font.pixelSize: Theme.notificationSmallSize
                                font.weight: Font.DemiBold
                            }

                            Label {
                                text: "✕"
                                color: clearGroupArea.containsMouse ? Theme.notificationText : Theme.notificationSecondary
                                font.pixelSize: Theme.notificationSmallSize

                                MouseArea {
                                    id: clearGroupArea
                                    anchors.fill: parent
                                    anchors.margins: -6
                                    hoverEnabled: true
                                    onClicked: Services.Notifications.clearApp(group.modelData.app)
                                    Accessible.role: Accessible.Button
                                    Accessible.name: "Clear " + group.modelData.app
                                    Accessible.onPressAction: Services.Notifications.clearApp(group.modelData.app)
                                }
                            }
                        }

                        Repeater {
                            model: group.modelData.items

                            NotificationCard {
                                required property var modelData

                                Layout.fillWidth: true
                                Layout.leftMargin: sheet.sideInset
                                Layout.rightMargin: sheet.sideInset
                                inCenter: true
                                notification: modelData.n
                                archived: modelData.entry
                                received: modelData.time || Date.now()
                                onSwiped: dismiss()
                            }
                        }
                    }
                }
            }
        }
    }

    component Label: Text {
        color: Theme.notificationText
        font.family: Theme.uiFontFamily
        font.pixelSize: Theme.notificationBodySize
        elide: Text.ElideRight
        textFormat: Text.PlainText
    }

    component Pill: Rectangle {
        id: pill

        property alias text: pillLabel.text
        property bool active: false
        signal clicked

        implicitWidth: pillLabel.implicitWidth + 20
        implicitHeight: pillLabel.implicitHeight + 10
        radius: height / 2
        color: active ? Theme.notificationLink : pillArea.containsMouse ? Theme.notificationButtonHover : Theme.notificationButton

        Label {
            id: pillLabel
            anchors.centerIn: parent
            color: pill.active ? "white" : Theme.notificationText
            font.pixelSize: Theme.notificationSmallSize
            font.weight: Font.Medium
        }

        MouseArea {
            id: pillArea
            anchors.fill: parent
            hoverEnabled: true
            onClicked: pill.clicked()
            Accessible.role: Accessible.Button
            Accessible.name: pillLabel.text
            Accessible.checkable: true
            Accessible.checked: pill.active
            Accessible.onPressAction: pill.clicked()
        }
    }
}
