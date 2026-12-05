// A dropdown under a bar item: a frosted sheet (blur of what is below), a
// grabbing popup opened through Menus, so one dropdown or menu is open at a
// time and a click outside, a click on the bar, or Escape closes it.
// Children are stacked in a column.
//
// Hanging (default): the sheet hangs from the bottom edge of the bar and
// the bar draws the open button as its tab (components/DropdownTab.qml,
// placed by lib/dropdown.js). The sheet has no top border; the bar's
// bottom line is its top edge. `hanging: false`: a card panelGap below
// the anchor (the window menu).
//
// `overlay`: items over the whole sheet, for a question (AgentsPanel's
// kill confirmation); the sheet grows to `overlayHeight` when the content
// is shorter. While `modal`, Escape emits modalCancelled instead of
// closing the dropdown.
pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls as Controls
import QtQuick.Layouts
import QtQuick.Shapes
import Quickshell
import Quickshell.Wayland
import qs
import "../lib/dropdown.js" as DropdownLib

PopupWindow {
    id: root

    property Item anchorItem: null
    property real panelWidth: 360
    property bool hanging: true
    default property alias content: column.data
    property alias spacing: column.spacing
    property alias overlay: overlayLayer.data
    property real overlayHeight: 0
    property bool modal: false

    signal modalCancelled

    // The bar window of the anchor; the linter types it as QObject.
    readonly property var barWindow: anchorItem ? anchorItem.QsWindow.window : null
    readonly property ShellScreen display: barWindow ? barWindow.screen : null // qmllint disable missing-property
    // The anchor's corner in bar window (= screen) coordinates. mapToItem
    // does not notify: the reads before it re-run the binding when the
    // anchor or its row moves or resizes, and on every open.
    readonly property point anchorPos: {
        if (!anchorItem)
            return Qt.point(0, 0);
        void [anchorItem.x, anchorItem.y, anchorItem.width, anchorItem.parent ? anchorItem.parent.x : 0, visible];
        return anchorItem.mapToItem(null, 0, 0);
    }
    // The tab: the anchor's width, the pill's height. A bar button's click
    // area spans the bar; its pill is centered in it (BarButton.qml).
    readonly property rect tab: Qt.rect(anchorPos.x, (Theme.barHeight - Theme.barButtonHeight) / 2, anchorItem ? anchorItem.width : 0, Theme.barButtonHeight)
    readonly property var place: DropdownLib.place(tab.x, tab.width, panelWidth, barWindow ? barWindow.width : panelWidth, Theme.panelEdgeMargin, Theme.panelTabFillet + Theme.panelRadius) // qmllint disable missing-property
    readonly property bool leftFlush: hanging && place.leftFlush
    readonly property bool rightFlush: hanging && place.rightFlush

    function dismiss() {
        visible = false;
    }

    // The linter cannot resolve PopupAnchor or its Margins (see Tooltip.qml).
    // Hanging: a 1 px anchor box ending on the bar's bottom edge at the
    // sheet's left x; the sheet opens down and right from its corner.
    // qmllint disable missing-property unqualified unresolved-type
    anchor.item: anchorItem
    anchor.rect.x: hanging ? place.x - tab.x : 0
    anchor.rect.y: hanging ? Theme.barHeight - anchorPos.y - 1 : 0
    anchor.rect.w: hanging ? 1 : (anchorItem ? anchorItem.width : 1)
    anchor.rect.h: hanging ? 1 : (anchorItem ? anchorItem.height : 1)
    anchor.edges: hanging ? Edges.Bottom | Edges.Left : Edges.Bottom
    anchor.gravity: hanging ? Edges.Bottom | Edges.Right : Edges.Bottom
    anchor.margins.top: hanging ? 0 : Theme.panelGap
    // qmllint enable missing-property unqualified unresolved-type
    grabFocus: true
    color: "transparent"
    implicitWidth: panelWidth
    implicitHeight: card.height
    BackgroundEffect.blurRegion: Region {
        item: card
        topLeftRadius: root.leftFlush ? 0 : Theme.panelRadius
        topRightRadius: root.rightFlush ? 0 : Theme.panelRadius
        bottomLeftRadius: Theme.panelRadius
        bottomRightRadius: Theme.panelRadius
    }

    onVisibleChanged: {
        if (visible)
            scrollArea.contentY = 0;
        else
            Menus.hidden(root);
    }

    Item {
        id: card

        width: parent.width
        readonly property real naturalHeight: Math.max(column.implicitHeight, root.overlayHeight) + 2 * Theme.panelPadding
        height: root.display ? Math.min(naturalHeight, root.display.height - Theme.barHeight - Theme.panelGap) : naturalHeight

        Rectangle {
            anchors.fill: parent
            visible: !root.hanging
            radius: Theme.panelRadius
            color: Theme.glassPanel
            border.width: 1
            border.color: Theme.glassBorder
        }

        // The hanging sheet: sides and bottom stroked, the top left open
        // (the fill closes along it). The top corners curve up into the
        // bar's bottom line; a flush side goes straight up into the tab.
        Shape {
            anchors.fill: parent
            visible: root.hanging
            preferredRendererType: Shape.CurveRenderer

            ShapePath {
                fillColor: Theme.glassPanel
                strokeColor: Theme.glassBorder
                strokeWidth: 1

                PathSvg {
                    path: DropdownLib.sheetPath(card.width, card.height, Theme.panelRadius, root.leftFlush, root.rightFlush)
                }
            }
        }

        Item {
            anchors.fill: parent
            focus: root.visible
            Keys.onEscapePressed: {
                if (root.modal)
                    root.modalCancelled();
                else
                    root.dismiss();
            }
        }

        Flickable {
            id: scrollArea

            anchors.fill: parent
            anchors.margins: Theme.panelPadding
            contentHeight: column.implicitHeight
            flickableDirection: Flickable.VerticalFlick
            boundsBehavior: Flickable.StopAtBounds
            interactive: contentHeight > height
            clip: interactive

            Controls.ScrollBar.vertical: Controls.ScrollBar {
                policy: Controls.ScrollBar.AsNeeded
            }

            ColumnLayout {
                id: column

                width: scrollArea.width
                spacing: Theme.px(12)
            }
        }

        Item {
            id: overlayLayer
            anchors.fill: parent
        }
    }
}
