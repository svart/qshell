// Desktop automation (deskctl): a pointer icon, red while automation drives
// this session, purple while nested desktops run, crossed out while
// automation is forbidden (Mod+Shift+Escape); hidden otherwise. The tooltip
// says which.
import QtQuick
import QtQuick.Layouts
import qs
import qs.components
import qs.services as Services

Item {
    id: root

    readonly property string mode: Services.Automation.state
    readonly property string summary: {
        const n = Services.Automation.nested;
        const nested = n === 0 ? "" : n === 1 ? "1 nested desktop runs" : n + " nested desktops run";
        switch (mode) {
        case "forbidden":
            return "Automation is forbidden on this desktop (Mod+Shift+Escape allows it)";
        case "session":
            return "Automation is driving this desktop" + (nested ? "  ·  " + nested : "");
        default:
            return nested;
        }
    }

    visible: mode !== ""
    implicitWidth: icon.width + 12
    implicitHeight: Theme.barHeight
    Layout.alignment: Qt.AlignVCenter
    Accessible.role: Accessible.Indicator
    Accessible.name: "Automation"
    Accessible.description: summary

    HoverHandler {
        id: hover
    }

    Icon {
        id: icon
        anchors.centerIn: parent
        name: root.mode === "forbidden" ? "pointer-off" : "pointer"
        size: Theme.barValueIconSize
        color: root.mode === "session" ? Theme.automationSession : root.mode === "nested" ? Theme.automationNested : Theme.automationForbidden
    }

    Tooltip {
        target: root
        hovered: hover.hovered

        TooltipText {
            text: root.summary
        }
    }
}
