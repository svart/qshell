// AI agents in the bar: a sparkle and the number of running agents (Claude
// Code, Codex, OpenCode, DeepSeek Harness, Qwen Code), daemons included; a
// grey sparkle alone when none runs. Click opens the list with directories.
import QtQuick
import qs
import qs.components
import qs.services as Services

BarButton {
    id: root

    readonly property int sessions: Services.Agents.sessions.length
    readonly property int count: sessions + Services.Agents.daemons.length

    padding: Theme.px(8)
    spacing: Theme.px(4)
    open: panel.visible
    accessibleName: "AI agents"
    Accessible.description: count > 0 ? count + " running" : "none running"
    Component.onDestruction: panel.dismiss()
    onClicked: {
        Services.Agents.refresh();
        Menus.toggle(panel);
    }

    AgentsPanel {
        id: panel
        anchorItem: root
    }

    Icon {
        name: "sparkle"
        size: Theme.barValueIconSize
        color: root.count > 0 ? Theme.accent : Theme.textSecondary
    }

    UiText {
        font.pixelSize: Theme.barFontSize
        visible: root.count > 0
        text: String(root.count)
        font.weight: Font.Medium
        tabular: true
    }

    Tooltip {
        target: root
        hovered: root.containsMouse

        TooltipText {
            text: {
                const parts = [];
                if (root.sessions > 0)
                    parts.push(root.sessions + (root.sessions === 1 ? " session" : " sessions"));
                for (const d of Services.Agents.daemons)
                    parts.push(d.name + " " + d.role + " (daemon)");
                return parts.join("  ·  ") || "No AI agents running";
            }
        }
    }
}
