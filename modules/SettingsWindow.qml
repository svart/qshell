// Settings window: a normal window with a page list on the left. Opens
// from the control center's gear button and IPC `settings`. Every change
// goes to Config (config.json) at once; there is no Save button.
// A singleton so the control center can open it; shell.qml touches it at
// start so the IPC handler exists before the first call.
pragma Singleton
pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs
import qs.components
import qs.services as Services
import "../lib/config.js" as ConfigLib
import "../lib/idle.js" as Idle

Singleton {
    id: root

    property bool open: false
    property string page: "idle"
    readonly property var pages: [
        {
            key: "idle",
            icon: "lock",
            label: "Lock and idle"
        }
    ]

    // The idle unit may have stopped since the last look.
    onOpenChanged: {
        if (open && Features.idle)
            Services.Idle.checkService();
    }

    IpcHandler {
        target: "settings"

        function open(): void {
            root.open = true;
        }

        function close(): void {
            root.open = false;
        }

        function toggle(): void {
            root.open = !root.open;
        }
    }

    component PageTitle: UiText {
        font.pixelSize: Theme.panelTitleSize + 4
        font.weight: Font.DemiBold
    }

    component SectionTitle: UiText {
        Layout.topMargin: 10
        font.pixelSize: Theme.panelSmallSize
        font.weight: Font.DemiBold
        color: Theme.textSecondary
    }

    component Note: UiText {
        Layout.fillWidth: true
        font.pixelSize: Theme.panelSmallSize
        color: Theme.textSecondary
        wrapMode: Text.WordWrap
    }

    // A rounded card that holds rows.
    component Group: Rectangle {
        default property alias content: groupColumn.data

        Layout.fillWidth: true
        implicitHeight: groupColumn.implicitHeight + 28
        radius: 14
        color: Theme.tile

        ColumnLayout {
            id: groupColumn
            x: 14
            y: 14
            width: parent.width - 28
            spacing: 16
        }
    }

    // Title and description on the left, a switch on the right.
    component SwitchRow: RowLayout {
        id: switchRow

        property string key: ""
        property string title: ""
        property string description: ""

        Layout.fillWidth: true
        spacing: 16

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 2

            UiText {
                Layout.fillWidth: true
                text: switchRow.title
                font.pixelSize: Theme.panelTextSize
            }

            Note {
                visible: switchRow.description !== ""
                text: switchRow.description
            }
        }

        Switch {
            checked: ConfigLib.get(Config.values, switchRow.key) === true
            onToggled: Config.set(switchRow.key, !checked)
        }
    }

    // Title and description, then a segmented choice across the full width.
    component ChoiceRow: ColumnLayout {
        id: choiceRow

        property string title: ""
        property string description: ""
        property var options: []
        property string current: ""
        signal selected(string key)

        Layout.fillWidth: true
        spacing: 6

        UiText {
            Layout.fillWidth: true
            text: choiceRow.title
            font.pixelSize: Theme.panelTextSize
        }

        Note {
            visible: choiceRow.description !== ""
            text: choiceRow.description
        }

        Segmented {
            Layout.fillWidth: true
            options: choiceRow.options
            current: choiceRow.current
            onSelected: key => choiceRow.selected(key)
        }
    }

    // Idle times in minutes for one config key.
    component MinutesRow: ChoiceRow {
        id: minutesRow

        property string key: ""
        property var presets: []
        readonly property int value: ConfigLib.get(Config.values, key)

        options: Idle.minuteOptions(presets, value)
        current: String(value)
        onSelected: k => Config.set(key, parseInt(k))
    }

    // Lock, screen off and suspend for "battery" or "ac".
    component PowerGroup: Group {
        id: powerGroup

        property string source: ""
        readonly property string prefix: "idle." + source + "."

        MinutesRow {
            key: powerGroup.prefix + "lockMinutes"
            presets: Theme.settingsLockPresets
            title: "Lock the screen after"
        }

        MinutesRow {
            key: powerGroup.prefix + "screenOffMinutes"
            presets: Theme.settingsLockPresets
            title: "Turn the screen off after"
        }

        MinutesRow {
            key: powerGroup.prefix + "suspendMinutes"
            presets: Theme.settingsSuspendPresets
            title: "Suspend after"
            description: Idle.suspendNote(Config.values.idle[powerGroup.source])
        }
    }

    component PageButton: MouseArea {
        id: pageButton

        required property var modelData
        readonly property bool current: root.page === modelData.key

        Layout.fillWidth: true
        implicitHeight: 36
        hoverEnabled: true
        onClicked: root.page = modelData.key

        Rectangle {
            anchors.fill: parent
            radius: 8
            color: pageButton.current ? Theme.accentSoft : pageButton.containsMouse ? Theme.hover : "transparent"
        }

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 10
            anchors.rightMargin: 10
            spacing: 10

            Icon {
                name: pageButton.modelData.icon
                size: 16
            }

            UiText {
                Layout.fillWidth: true
                text: pageButton.modelData.label
                font.pixelSize: Theme.panelTextSize
                font.weight: pageButton.current ? Font.DemiBold : Font.Normal
            }
        }
    }

    LazyLoader {
        active: root.open

        FloatingWindow {
            title: Theme.settingsTitle
            implicitWidth: Theme.settingsWidth
            implicitHeight: Theme.settingsHeight
            minimumSize: Qt.size(Theme.settingsSidebarWidth + 400, 360)
            color: Theme.settingsBackground
            visible: true
            // Closed by the compositor (e.g. a close-window bind).
            onVisibleChanged: {
                if (!visible)
                    root.open = false;
            }

            Shortcut {
                sequence: "Escape"
                onActivated: root.open = false
            }

            RowLayout {
                anchors.fill: parent
                spacing: 0

                Rectangle {
                    Layout.fillHeight: true
                    Layout.preferredWidth: Theme.settingsSidebarWidth
                    color: Theme.settingsSidebar

                    ColumnLayout {
                        anchors.fill: parent
                        anchors.margins: 12
                        spacing: 2

                        Repeater {
                            model: root.pages

                            PageButton {}
                        }

                        Item {
                            Layout.fillHeight: true
                        }
                    }
                }

                Flickable {
                    id: pageArea

                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    contentHeight: pageColumn.implicitHeight + 2 * Theme.settingsPadding
                    boundsBehavior: Flickable.StopAtBounds
                    clip: true

                    // ---- Lock and idle ----
                    ColumnLayout {
                        id: pageColumn

                        visible: root.page === "idle"
                        x: Theme.settingsPadding
                        y: Theme.settingsPadding
                        width: pageArea.width - 2 * Theme.settingsPadding
                        spacing: 8

                        PageTitle {
                            text: "Lock and idle"
                        }

                        Note {
                            text: "Times count from the last key press or pointer move. swayidle (qshell-idle.service) runs them, also while the shell is down."
                        }

                        Note {
                            readonly property string unitState: Features.idle ? Services.Idle.serviceState : "active"

                            visible: unitState !== "" && unitState !== "active" && unitState !== "activating"
                            color: Theme.warning
                            text: unitState === "not-installed" ? "qshell-idle.service is not installed, so these times do nothing. Run make install in the qshell repo." : "qshell-idle.service is " + unitState + ", so these times do nothing. See journalctl --user -u qshell-idle."
                        }

                        SectionTitle {
                            text: "ON BATTERY"
                        }

                        PowerGroup {
                            source: "battery"
                        }

                        SectionTitle {
                            text: "ON AC"
                        }

                        PowerGroup {
                            source: "ac"
                        }

                        SectionTitle {
                            text: "SLEEP"
                        }

                        Group {
                            SwitchRow {
                                key: "idle.lockBeforeSleep"
                                title: "Lock before sleep"
                                description: "Closing the lid, the Sleep button and idle suspend lock the screen first."
                            }
                        }

                        SectionTitle {
                            text: "LOCK SCREEN"
                        }

                        Group {
                            Note {
                                visible: Features.idle && Services.Idle.lockManagedElsewhere
                                text: "~/.config/swaylock/config was not written by qshell, so these options are not applied. Delete it to let qshell manage it."
                                color: Theme.warning
                            }

                            ChoiceRow {
                                title: "Background"
                                description: Config.values.lock.background === "color" ? "Color #" + Config.values.lock.color + " (lock.color in config.json)." : "The current wallpaper."
                                options: [
                                    {
                                        key: "wallpaper",
                                        label: "Wallpaper"
                                    },
                                    {
                                        key: "color",
                                        label: "Solid color"
                                    }
                                ]
                                current: Config.values.lock.background
                                onSelected: key => Config.set("lock.background", key)
                            }

                            SwitchRow {
                                key: "lock.showKeyboardLayout"
                                title: "Show the keyboard layout"
                                description: "While you type the password, so a wrong layout is easy to see."
                            }

                            SwitchRow {
                                key: "lock.showFailedAttempts"
                                title: "Show failed attempts"
                            }

                            SwitchRow {
                                key: "lock.showCapsLock"
                                title: "Show Caps Lock"
                            }

                            SwitchRow {
                                key: "lock.ignoreEmptyPassword"
                                title: "Ignore an empty password"
                                description: "Enter with no password does not count as a failed attempt."
                            }
                        }
                    }
                }
            }
        }
    }
}
