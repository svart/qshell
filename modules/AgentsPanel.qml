// AI agents that run now: a card per agent (Claude Code, Codex, OpenCode,
// DeepSeek Harness) under its mark, with one row per session: its
// directory, the full path and terminal, how long it runs. Daemons (Codex
// app server, OpenCode server, dsh web) under "Background daemons", apart
// from sessions.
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

    panelWidth: Theme.agentsPanelWidth
    spacing: 10

    component Card: Rectangle {
        default property alias content: cardColumn.data

        Layout.fillWidth: true
        implicitHeight: cardColumn.implicitHeight + 24
        radius: 14
        color: Theme.tile

        ColumnLayout {
            id: cardColumn
            x: 12
            y: 12
            width: parent.width - 24
            spacing: 10
        }
    }

    // A title, with the agent's mark when `icon` is set, and a detail on the right.
    component SectionTitle: RowLayout {
        id: sectionTitle

        property string icon: ""
        property string title: ""
        property string detail: ""

        Layout.fillWidth: true
        spacing: 10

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

    // One session or daemon: icon, title and running time; under them a
    // detail line across the full width.
    component AgentRow: GridLayout {
        id: agentRow

        property string icon: ""
        property string title: ""
        property string detail: ""
        property string time: ""

        Layout.fillWidth: true
        columns: 3
        columnSpacing: 10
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
        Layout.leftMargin: 4
        Layout.rightMargin: 4
        title: "AI Agents"
        detail: root.count === 0 ? "none running" : root.count + " running"
    }

    Repeater {
        model: root.sections

        Card {
            id: section

            required property var modelData

            SectionTitle {
                icon: section.modelData.icon
                title: section.modelData.name
                detail: String(section.modelData.entries.length)
            }

            Repeater {
                model: section.modelData.entries

                AgentRow {
                    required property var modelData

                    icon: modelData.kind === "terminal" ? "terminal" : "sparkle"
                    title: modelData.dir
                    detail: modelData.path + " · " + (modelData.tty || "no terminal")
                    time: AgentsLib.duration(modelData.seconds)
                }
            }
        }
    }

    UiText {
        visible: Services.Agents.daemons.length > 0
        Layout.leftMargin: 4
        Layout.topMargin: 4
        text: "Background daemons"
        color: Theme.textSecondary
        font.pixelSize: Theme.panelSmallSize
        font.weight: Font.DemiBold
    }

    Card {
        visible: Services.Agents.daemons.length > 0

        Repeater {
            model: Services.Agents.daemons

            AgentRow {
                required property var modelData

                icon: "server"
                title: modelData.name + " " + modelData.role
                detail: modelData.path + (modelData.processes > 1 ? " · " + modelData.processes + " processes" : "")
                time: AgentsLib.duration(modelData.seconds)
            }
        }
    }
}
