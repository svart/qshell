// AI agents that run now: a card per agent (Claude Code, Codex, OpenCode,
// DeepSeek Harness, Qwen Code) under its mark, with one row per session:
// its directory, the full path and terminal, how long it runs. Daemons
// (Codex app server, OpenCode server, dsh web, qwen serve) under
// "Background daemons", apart from sessions. The × at the end of a row
// asks over the dimmed sheet, then sends SIGTERM to the row's processes.
pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import qs
import qs.components
import qs.services as Services
import "../lib/agents.js" as AgentsLib

Dropdown {
    id: root

    readonly property var sections: AgentsLib.sections(Services.Agents.sessions)
    readonly property int count: Services.Agents.sessions.length + Services.Agents.daemons.length

    // The row to kill while its confirmation shows: { question, detail, pids }.
    property var pending: null

    // Ask before killing `entry` (a session or daemon), named `what`.
    function ask(entry, what) {
        const n = entry.pids.length;
        pending = {
            question: "Are you sure you want to kill " + what + "?",
            detail: entry.path + " · " + (n === 1 ? "pid " + entry.pids[0] : n + " processes: " + entry.pids.join(", ")) + "\nIt gets SIGTERM; work it has not saved may be lost.",
            pids: entry.pids
        };
    }

    panelWidth: Theme.agentsPanelWidth
    spacing: Theme.px(10)
    modal: pending !== null
    overlayHeight: pending ? confirm.implicitHeight : 0
    onModalCancelled: pending = null
    onVisibleChanged: {
        if (!visible)
            pending = null;
    }

    component Card: Rectangle {
        default property alias content: cardColumn.data

        Layout.fillWidth: true
        implicitHeight: cardColumn.implicitHeight + 24
        radius: Theme.px(14)
        color: Theme.tile

        ColumnLayout {
            id: cardColumn
            x: 12
            y: 12
            width: parent.width - 24
            spacing: Theme.px(10)
        }
    }

    // A title, with the agent's mark when `icon` is set, and a detail on the right.
    component SectionTitle: RowLayout {
        id: sectionTitle

        property string icon: ""
        property string title: ""
        property string detail: ""

        Layout.fillWidth: true
        spacing: Theme.px(10)

        Icon {
            visible: sectionTitle.icon !== ""
            name: sectionTitle.icon
            size: Theme.agentsRowIconSize
        }

        UiText {
            Layout.fillWidth: true
            text: sectionTitle.title
            font.pixelSize: Theme.panelTextSize
            font.weight: Font.DemiBold
        }

        UiText {
            text: sectionTitle.detail
            color: Theme.textSecondary
            font.pixelSize: Theme.panelSmallSize
            tabular: true
        }
    }

    // A round × that turns red on hover.
    component KillButton: MouseArea {
        id: killButton

        implicitWidth: Theme.agentsKillButtonSize
        implicitHeight: Theme.agentsKillButtonSize
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor

        Rectangle {
            anchors.fill: parent
            radius: width / 2
            color: killButton.pressed ? Theme.pressed : killButton.containsMouse ? Theme.hover : "transparent"
        }

        Icon {
            anchors.centerIn: parent
            name: "x"
            size: Theme.agentsKillIconSize
            color: killButton.containsMouse ? Theme.critical : Theme.textSecondary
        }
    }

    // A button of the confirmation; `danger` is red.
    component DialogButton: MouseArea {
        id: dialogButton

        property string label: ""
        property bool danger: false

        implicitWidth: Math.max(96, buttonText.implicitWidth + 28)
        implicitHeight: buttonText.implicitHeight + 14
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor

        Rectangle {
            anchors.fill: parent
            radius: Theme.px(8)
            color: dialogButton.danger ? (dialogButton.containsMouse ? Qt.darker(Theme.critical, 1.12) : Theme.critical) : dialogButton.containsMouse ? Theme.pressed : Theme.hover
        }

        UiText {
            id: buttonText
            anchors.centerIn: parent
            text: dialogButton.label
            color: dialogButton.danger ? "#ffffff" : Theme.text
            font.pixelSize: Theme.panelSmallSize
            font.weight: dialogButton.danger ? Font.DemiBold : Font.Medium
        }
    }

    // One session or daemon: icon, title and running time; under them a
    // detail line; the kill button on the right across both lines.
    component AgentRow: GridLayout {
        id: agentRow

        property string icon: ""
        property string title: ""
        property string detail: ""
        property string time: ""

        signal killRequested

        Layout.fillWidth: true
        columns: 4
        columnSpacing: Theme.px(10)
        rowSpacing: 1

        Icon {
            name: agentRow.icon
            size: Theme.agentsRowIconSize
            color: Theme.textSecondary
        }

        UiText {
            Layout.fillWidth: true
            text: agentRow.title
            font.pixelSize: Theme.panelTextSize
            font.weight: Font.Medium
            elide: Text.ElideRight
        }

        UiText {
            text: agentRow.time
            color: Theme.textSecondary
            font.pixelSize: Theme.panelSmallSize
            tabular: true
        }

        KillButton {
            Layout.row: 0
            Layout.column: 3
            Layout.rowSpan: 2
            Layout.alignment: Qt.AlignVCenter
            onClicked: agentRow.killRequested()
        }

        UiText {
            Layout.row: 1
            Layout.column: 1
            Layout.columnSpan: 2
            Layout.fillWidth: true
            text: agentRow.detail
            color: Theme.textSecondary
            font.pixelSize: Theme.panelSmallSize
            elide: Text.ElideMiddle
        }
    }

    SectionTitle {
        Layout.leftMargin: Theme.px(4)
        Layout.rightMargin: Theme.px(4)
        title: "AI Agents"
        detail: root.count === 0 ? "none running" : root.count + " running"
    }

    Repeater {
        // Keep delegates alive across polls; replacing an array model
        // recreates MouseAreas before the layout settles under the pointer.
        model: root.sections.length

        Card {
            id: section

            required property int index
            // A removed delegate can evaluate once before Repeater destroys it.
            readonly property var modelData: root.sections[index] ?? { icon: "", name: "", entries: [] }

            SectionTitle {
                icon: section.modelData.icon
                title: section.modelData.name
                detail: String(section.modelData.entries.length)
            }

            Repeater {
                model: section.modelData.entries.length

                AgentRow {
                    required property int index
                    readonly property var modelData: section.modelData.entries[index] ?? { kind: "", dir: "", path: "", tty: "", seconds: 0 }

                    icon: modelData.kind === "terminal" ? "terminal" : "sparkle"
                    title: modelData.dir
                    detail: modelData.path + " · " + (modelData.tty || "no terminal")
                    time: AgentsLib.duration(modelData.seconds)
                    onKillRequested: root.ask(modelData, modelData.name + " in " + modelData.dir)
                }
            }
        }
    }

    UiText {
        visible: Services.Agents.daemons.length > 0
        Layout.leftMargin: Theme.px(4)
        Layout.topMargin: Theme.px(4)
        text: "Background daemons"
        color: Theme.textSecondary
        font.pixelSize: Theme.panelSmallSize
        font.weight: Font.DemiBold
    }

    Card {
        visible: Services.Agents.daemons.length > 0

        Repeater {
            model: Services.Agents.daemons.length

            AgentRow {
                required property int index
                readonly property var modelData: Services.Agents.daemons[index] ?? { icon: "", name: "", role: "", path: "", processes: 0, seconds: 0 }

                icon: modelData.icon
                title: modelData.name + " " + modelData.role
                detail: modelData.path + (modelData.processes > 1 ? " · " + modelData.processes + " processes" : "")
                time: AgentsLib.duration(modelData.seconds)
                onKillRequested: root.ask(modelData, modelData.name + " " + modelData.role + " in " + modelData.dir)
            }
        }
    }

    // The confirmation: a card over the dimmed sheet. The dim takes every
    // click and hover from the rows under it; Escape cancels (Dropdown).
    overlay: MouseArea {
        anchors.fill: parent
        visible: root.pending !== null
        hoverEnabled: true
        acceptedButtons: Qt.AllButtons

        Rectangle {
            anchors.fill: parent
            anchors.leftMargin: 1
            anchors.rightMargin: 1
            anchors.bottomMargin: 1
            topLeftRadius: root.hanging ? 0 : Theme.panelRadius - 1
            topRightRadius: root.hanging ? 0 : Theme.panelRadius - 1
            bottomLeftRadius: Theme.panelRadius - 1
            bottomRightRadius: Theme.panelRadius - 1
            color: Theme.agentsConfirmScrim
        }

        Rectangle {
            id: confirm

            anchors.centerIn: parent
            width: parent.width - 2 * Theme.panelPadding
            implicitHeight: confirmColumn.implicitHeight + 32
            height: implicitHeight
            radius: Theme.px(14)
            color: Theme.agentsConfirmCard
            border.width: 1
            border.color: Theme.glassBorder

            ColumnLayout {
                id: confirmColumn

                x: 16
                y: 16
                width: parent.width - 32
                spacing: Theme.px(6)

                UiText {
                    Layout.fillWidth: true
                    text: root.pending ? root.pending.question : ""
                    font.pixelSize: Theme.panelTextSize
                    font.weight: Font.DemiBold
                    wrapMode: Text.Wrap
                }

                UiText {
                    Layout.fillWidth: true
                    text: root.pending ? root.pending.detail : ""
                    color: Theme.textSecondary
                    font.pixelSize: Theme.panelSmallSize
                    wrapMode: Text.Wrap
                }

                RowLayout {
                    Layout.fillWidth: true
                    Layout.topMargin: Theme.px(8)
                    spacing: Theme.px(8)

                    Item {
                        Layout.fillWidth: true
                    }

                    DialogButton {
                        label: "Cancel"
                        onClicked: root.pending = null
                    }

                    DialogButton {
                        label: "Yes, kill"
                        danger: true
                        onClicked: {
                            Services.Agents.kill(root.pending.pids);
                            root.pending = null;
                        }
                    }
                }
            }
        }
    }
}
