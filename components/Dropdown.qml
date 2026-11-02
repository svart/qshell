// A dropdown under a bar item: a frosted card (blur of what is below), a
// grabbing popup opened through Menus, so one dropdown or menu is open at a
// time and a click outside, a click on the bar, or Escape closes it.
// Children are stacked in a column.
pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import qs

PopupWindow {
    id: root

    property Item anchorItem: null
    property real panelWidth: 360
    default property alias content: column.data
    property alias spacing: column.spacing

    function dismiss() {
        visible = false;
    }

    // The linter cannot resolve PopupAnchor or its Margins (see Tooltip.qml).
    // qmllint disable missing-property unqualified unresolved-type
    anchor.item: anchorItem
    anchor.edges: Edges.Bottom
    anchor.gravity: Edges.Bottom
    anchor.margins.top: Theme.panelGap
    // qmllint enable missing-property unqualified unresolved-type
    grabFocus: true
    color: "transparent"
    implicitWidth: panelWidth
    implicitHeight: card.height
    BackgroundEffect.blurRegion: Region {
        item: card
        radius: Theme.panelRadius
    }

    onVisibleChanged: {
        if (!visible)
            Menus.hidden(root);
    }

    Rectangle {
        id: card

        width: parent.width
        height: column.implicitHeight + 2 * Theme.panelPadding
        radius: Theme.panelRadius
        color: Theme.glassPanel
        border.width: 1
        border.color: Theme.glassBorder

        Item {
            anchors.fill: parent
            focus: root.visible
            Keys.onEscapePressed: root.dismiss()
        }

        ColumnLayout {
            id: column

            x: Theme.panelPadding
            y: Theme.panelPadding
            width: parent.width - 2 * Theme.panelPadding
            spacing: 12
        }
    }
}
