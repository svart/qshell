// The tab of an open hanging dropdown, drawn on the bar under its button:
// the button's shape in the sheet's color, its sides turning out through
// concave fillets into the bar's bottom line (lib/dropdown.js tabPath).
// The bar leaves its bottom line out under it (gapStart, gapEnd).
import QtQuick
import QtQuick.Shapes
import qs
import "../lib/dropdown.js" as DropdownLib

Shape {
    id: root

    // The open Dropdown, or null; untyped to avoid a components cycle.
    property var dropdown: null
    readonly property real f: Theme.panelTabFillet
    readonly property bool leftFlush: dropdown ? dropdown.leftFlush : false
    readonly property bool rightFlush: dropdown ? dropdown.rightFlush : false
    readonly property rect tab: dropdown ? dropdown.tab : Qt.rect(0, 0, 0, 0)
    // Where the bar's bottom line stops and starts again.
    readonly property real gapStart: leftFlush ? tab.x : tab.x - f
    readonly property real gapEnd: rightFlush ? tab.x + tab.width : tab.x + tab.width + f

    visible: dropdown !== null
    x: tab.x - f
    y: tab.y
    width: tab.width + 2 * f
    height: Theme.barHeight - tab.y
    preferredRendererType: Shape.CurveRenderer

    ShapePath {
        fillColor: Theme.panelTab
        strokeColor: "transparent"
        strokeWidth: 0

        PathSvg {
            path: DropdownLib.tabPath(root.tab.width, root.height, root.f, Theme.barButtonRadius, root.leftFlush, root.rightFlush, true)
        }
    }

    ShapePath {
        fillColor: "transparent"
        strokeColor: Theme.glassBorder
        strokeWidth: 1

        PathSvg {
            path: DropdownLib.tabPath(root.tab.width, root.height, root.f, Theme.barButtonRadius, root.leftFlush, root.rightFlush, false)
        }
    }
}
