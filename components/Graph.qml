// A filled line graph of recent values (newest at the right), drawn with
// QtQuick.Shapes. `capacity` samples span the width.
import QtQuick
import QtQuick.Shapes
import qs
import "../lib/graph.js" as GraphLib

Item {
    id: root

    property var values: []
    property real minValue: 0
    property real maxValue: 100
    property int capacity: 60
    property color color: Theme.accent

    readonly property var pts: GraphLib.points(values, minValue, maxValue, width, height, capacity).map(p => Qt.point(p[0], p[1]))

    implicitHeight: 48

    Shape {
        anchors.fill: parent
        visible: root.pts.length > 1
        preferredRendererType: Shape.CurveRenderer

        ShapePath {
            strokeColor: "transparent"
            fillColor: Qt.rgba(root.color.r, root.color.g, root.color.b, 0.22)

            PathPolyline {
                path: root.pts.length > 1 ? [Qt.point(root.pts[0].x, root.height)].concat(root.pts).concat([Qt.point(root.width, root.height)]) : []
            }
        }

        ShapePath {
            strokeColor: root.color
            strokeWidth: 2
            fillColor: "transparent"
            joinStyle: ShapePath.RoundJoin
            capStyle: ShapePath.RoundCap

            PathPolyline {
                path: root.pts
            }
        }
    }
}
