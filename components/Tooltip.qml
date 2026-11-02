// A tooltip popup centered under a bar item, shown after hovering for Theme.tooltipDelay.
// Children are stacked in a column.
import QtQuick
import Quickshell
import qs

PopupWindow {
    id: root

    required property Item target
    required property bool hovered
    default property alias content: column.data

    property bool delayPassed: false

    // The linter cannot resolve PopupAnchor through Quickshell's _Window module;
    // the properties exist (quickshell-core.qmltypes) and work at runtime.
    // qmllint disable missing-property
    anchor.item: target
    anchor.edges: Edges.Bottom
    anchor.gravity: Edges.Bottom
    // qmllint enable missing-property
    implicitWidth: column.implicitWidth + 2 * Theme.tooltipPaddingX
    implicitHeight: column.implicitHeight + 2 * Theme.tooltipPaddingY
    color: Theme.tooltipBackground
    // No tooltips while a menu is open: a popup created then would stack
    // on the menu's grab (Qt warns and reparents it).
    visible: hovered && delayPassed && Menus.current === null

    onHoveredChanged: delayPassed = false

    Timer {
        interval: Theme.tooltipDelay
        running: root.hovered && !root.delayPassed
        onTriggered: root.delayPassed = true
    }

    Column {
        id: column
        x: Theme.tooltipPaddingX
        y: Theme.tooltipPaddingY
    }
}
