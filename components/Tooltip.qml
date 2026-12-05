// A tooltip under a bar item, shown after hovering for Theme.tooltipDelay:
// a small frosted card in the v3 palette. Children are stacked in a column;
// use TooltipText for them.
import QtQuick
import Quickshell
import Quickshell.Wayland
import qs

PopupWindow {
    id: root

    required property Item target
    required property bool hovered
    default property alias content: column.data

    property bool delayPassed: false

    // The linter cannot resolve PopupAnchor through Quickshell's _Window module;
    // the properties exist (quickshell-core.qmltypes) and work at runtime.
    // qmllint disable missing-property unqualified unresolved-type
    anchor.item: target
    anchor.edges: Edges.Bottom
    anchor.gravity: Edges.Bottom
    anchor.margins.top: Theme.panelGap
    // qmllint enable missing-property unqualified unresolved-type
    implicitWidth: column.implicitWidth + 2 * Theme.tooltipPaddingX
    implicitHeight: column.implicitHeight + 2 * Theme.tooltipPaddingY
    color: "transparent"
    BackgroundEffect.blurRegion: Region {
        item: card
        radius: Theme.tooltipRadius
    }
    // No tooltips while a menu is open: a popup created then would stack
    // on the menu's grab (Qt warns and reparents it).
    visible: hovered && delayPassed && Menus.current === null

    onHoveredChanged: delayPassed = false

    Timer {
        interval: Theme.tooltipDelay
        running: root.hovered && !root.delayPassed
        onTriggered: root.delayPassed = true
    }

    Rectangle {
        id: card

        anchors.fill: parent
        radius: Theme.tooltipRadius
        color: Theme.glassPanel
        border.width: 1
        border.color: Theme.glassBorder
    }

    Column {
        id: column
        x: Theme.tooltipPaddingX
        y: Theme.tooltipPaddingY
        spacing: Theme.px(2)
    }
}
