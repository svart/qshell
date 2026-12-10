pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls as Controls
import QtQuick.Layouts
import qs
import qs.components
import qs.services as Services

ColumnLayout {
    id: root

    signal profileOpened

    readonly property var status: Services.Monitors.status
    readonly property bool busy: Services.Monitors.changing || status?.trial != null
    readonly property string problem: Services.Monitors.serviceError || Services.Monitors.statusError || (root.status?.last_apply?.success === false ? root.status.last_apply.error || "The last profile could not be applied." : "")
    spacing: Theme.px(16)

    Component.onCompleted: Services.Monitors.watching = true
    Component.onDestruction: Services.Monitors.watching = false

    Panel {
        RowLayout {
            Layout.fillWidth: true
            spacing: Theme.px(12)

            ColumnLayout {
                Layout.fillWidth: true
                spacing: Theme.px(3)

                UiText {
                    text: "Apply profiles automatically"
                    font.pixelSize: Theme.settingsTextSize
                    font.weight: Font.DemiBold
                }

                UiText {
                    Layout.fillWidth: true
                    color: Services.Monitors.automatic && !Services.Monitors.active ? Theme.warning : Theme.textSecondary
                    font.pixelSize: Theme.settingsSmallSize
                    wrapMode: Text.WordWrap
                    text: {
                        if (!Services.Monitors.installed)
                            return "Monitor service unavailable";
                        if (!Services.Monitors.automatic)
                            return "Profiles apply when you choose Apply";
                        if (!Services.Monitors.active)
                            return "Automatic switching is enabled. The service is stopped.";
                        if (root.status?.manual_profile)
                            return "Automatic switching paused · " + root.status.manual_profile;
                        if (root.status?.manual_layout)
                            return "Automatic switching paused · Manual layout";
                        return root.status?.selected_profile ? "Active profile · " + root.status.selected_profile : "Waiting for a matching profile";
                    }
                }
            }

            SettingsAction {
                text: "Resume automatic switching"
                quiet: true
                visible: Services.Monitors.active && (root.status?.manual_profile != null || root.status?.manual_layout === true)
                enabled: !root.busy
                onClicked: Services.Monitors.request({
                    type: "clear_manual_profile"
                })
            }

            Switch {
                accessibleName: "Apply profiles automatically"
                enabled: Services.Monitors.installed && !root.busy && !root.status?.manual_worker
                checked: Services.Monitors.automatic
                onToggled: Services.Monitors.setAutomatic(!checked)
            }
        }
    }

    Item {
        visible: root.status?.trial != null

        Controls.Dialog {
            parent: Controls.Overlay.overlay
            anchors.centerIn: Controls.Overlay.overlay
            width: Theme.px(390)
            padding: Theme.px(20)
            modal: true
            visible: root.status?.trial != null
            closePolicy: Controls.Popup.NoAutoClose

            background: Rectangle {
                radius: Theme.px(14)
                color: Theme.settingsBackground
                border.color: Theme.groupBorder
            }

            contentItem: ColumnLayout {
                spacing: Theme.px(14)

                UiText {
                    text: "Keep this monitor layout?"
                    font.pixelSize: Theme.settingsTitleSize
                    font.weight: Font.DemiBold
                }

                UiText {
                    text: "Reverting in " + Math.ceil((root.status?.trial?.remaining_ms ?? 0) / 1000) + " s"
                    font.pixelSize: Theme.settingsTextSize
                    color: Theme.textSecondary
                }

                RowLayout {
                    Layout.alignment: Qt.AlignRight
                    spacing: Theme.px(8)

                    SettingsAction {
                        text: "Revert"
                        enabled: root.status?.trial != null && !Services.Monitors.changing
                        onClicked: Services.Monitors.request({
                            type: "finish_trial",
                            id: root.status.trial.id,
                            keep: false
                        })
                    }

                    SettingsAction {
                        text: "Keep changes"
                        primary: true
                        enabled: root.status?.trial != null && !Services.Monitors.changing
                        onClicked: Services.Monitors.request({
                            type: "finish_trial",
                            id: root.status.trial.id,
                            keep: true
                        })
                    }
                }
            }
        }
    }

    UiText {
        Layout.fillWidth: true
        color: Theme.warning
        font.pixelSize: Theme.settingsSmallSize
        wrapMode: Text.WordWrap
        visible: text !== ""
        text: root.problem
    }

    MonitorLayoutEditor {
        id: editor

        Layout.fillWidth: true
        status: root.status
        visible: root.status !== null
    }

    ColumnLayout {
        Layout.fillWidth: true
        visible: root.status !== null
        spacing: Theme.px(8)

        UiText {
            text: "Saved profiles"
            font.pixelSize: Theme.settingsTitleSize
            font.weight: Font.DemiBold
        }

        Panel {
            inset: Theme.px(10)
            spacing: Theme.px(4)

            UiText {
                Layout.fillWidth: true
                Layout.margins: Theme.px(4)
                visible: root.status?.profiles.length === 0
                text: "No saved profiles"
                color: Theme.textSecondary
                font.pixelSize: Theme.settingsTextSize
            }

            Repeater {
                model: root.status?.profiles ?? []

                delegate: Rectangle {
                    id: profileRow

                    required property var modelData
                    readonly property bool selected: root.status?.selected_profile === modelData.name
                    readonly property bool editing: editor.original?.name === modelData.name
                    readonly property bool matches: modelData.enabled && modelData.matches
                    Layout.fillWidth: true
                    implicitHeight: profileContent.implicitHeight + Theme.px(12)
                    radius: Theme.px(8)
                    color: editing ? Theme.accentSoft : "transparent"

                    RowLayout {
                        id: profileContent

                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        anchors.margins: Theme.px(6)
                        spacing: Theme.px(10)

                        Rectangle {
                            Layout.preferredWidth: Theme.px(8)
                            Layout.preferredHeight: Theme.px(8)
                            radius: width / 2
                            color: profileRow.selected ? Theme.accent : profileRow.matches ? Theme.graphSecondary : Theme.textFaint
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: Theme.px(2)

                            UiText {
                                Layout.fillWidth: true
                                text: profileRow.modelData.name
                                font.pixelSize: Theme.settingsTextSize
                                font.weight: Font.DemiBold
                                elide: Text.ElideRight
                            }

                            UiText {
                                Layout.fillWidth: true
                                color: Theme.textSecondary
                                font.pixelSize: Theme.settingsSmallSize
                                elide: Text.ElideRight
                                text: profileRow.selected ? "Selected" : !profileRow.modelData.enabled ? "Disabled" : profileRow.modelData.matches ? "Matches connected displays" : "Displays unavailable"
                            }
                        }

                        SettingsAction {
                            text: "Edit"
                            quiet: true
                            Accessible.name: "Edit " + profileRow.modelData.name
                            enabled: !root.busy
                            onClicked: {
                                editor.edit(profileRow.modelData.profile);
                                root.profileOpened();
                            }
                        }

                        SettingsAction {
                            text: "Apply"
                            Accessible.name: "Apply " + profileRow.modelData.name
                            enabled: profileRow.matches && !root.busy && (Services.Monitors.active || !Services.Monitors.automatic)
                            onClicked: Services.Monitors.request({
                                type: "begin_trial",
                                target: {
                                    kind: "saved",
                                    name: profileRow.modelData.name
                                }
                            })
                        }
                    }
                }
            }
        }
    }

    component Panel: Rectangle {
        id: panel

        default property alias content: column.data
        property int inset: Theme.px(14)
        property alias spacing: column.spacing

        Layout.fillWidth: true
        implicitHeight: column.implicitHeight + 2 * inset
        radius: Theme.px(12)
        color: Theme.tile
        border.color: Theme.groupBorder

        ColumnLayout {
            id: column
            x: panel.inset
            y: panel.inset
            width: panel.width - 2 * panel.inset
        }
    }
}
