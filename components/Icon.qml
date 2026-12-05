// A stroke icon from lib/iconpaths.js, drawn as vector paths in `color`
// (24x24 grid scaled to `size`; the stroke scales with it, as in SVG).
import QtQuick
import QtQuick.Shapes
import qs
import "../lib/iconpaths.js" as IconPaths

Item {
    id: root

    property string name: ""
    property color color: Theme.text
    property real size: Theme.px(16)
    property real strokeWidth: 2

    readonly property var paths: IconPaths.paths(name)

    implicitWidth: size
    implicitHeight: size

    Shape {
        width: 24
        height: 24
        scale: root.size / 24
        transformOrigin: Item.TopLeft
        preferredRendererType: Shape.CurveRenderer

        ShapePath {
            strokeColor: root.paths.stroke !== "" ? root.color : "transparent"
            strokeWidth: root.strokeWidth
            fillColor: "transparent"
            capStyle: ShapePath.RoundCap
            joinStyle: ShapePath.RoundJoin

            PathSvg {
                path: root.paths.stroke
            }
        }

        ShapePath {
            strokeColor: "transparent"
            fillColor: root.paths.fill !== "" ? root.color : "transparent"

            PathSvg {
                path: root.paths.fill
            }
        }
    }
}
