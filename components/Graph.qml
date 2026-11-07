pragma ComponentBehavior: Bound
// A filled line graph of recent values (newest at the right), drawn with
// QtQuick.Shapes. `capacity` samples span the width. Optional:
// - guides: thin solid lines at fixed values (scale ends);
// - bands: [{ value, color }], the part of the graph above a value drawn
//   in that color;
// - marks: [{ value, color, label, labelColor }], dashed lines; which
//   ones to show: GraphLib.markLines. A label sits at the left above its
//   line, in a strip Theme.graphLabelRoom high that the scale must leave
//   free (GraphLib.fillBelowLabel). A mark outside the scale is not drawn.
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
    property var guides: []
    property var bands: []
    property var marks: []

    readonly property var pts: GraphLib.points(values, minValue, maxValue, width, height, capacity).map(p => Qt.point(p[0], p[1]))

    function yOf(value) {
        return GraphLib.valueY(value, minValue, maxValue, height);
    }

    // A 1 px line kept inside the box.
    function lineY(value) {
        return Math.max(0.5, Math.min(height - 0.5, yOf(value)));
    }

    implicitHeight: Theme.graphHeight


    // Under the graph; a 1 px line kept inside the box at the ends.
    Repeater {
        model: root.guides

        Rectangle {
            required property real modelData

            y: Math.max(0, Math.min(root.height - 1, root.yOf(modelData) - 0.5))
            width: root.width
            height: 1
            color: Theme.graphGuide
        }
    }

    // The graph once per color strip, each copy clipped to its strip. The
    // outer strips reach 2 px past the box so the line is not cut there.
    Repeater {
        model: GraphLib.bandLayers(root.bands, root.color, root.minValue, root.maxValue, root.height)

        Item {
            id: strip

            required property var modelData
            readonly property real from: modelData.top <= 0 ? -2 : modelData.top
            readonly property real to: modelData.bottom >= root.height ? root.height + 2 : modelData.bottom
            readonly property color tint: modelData.color

            y: from
            width: root.width
            height: Math.max(0, to - from)
            clip: true

            Shape {
                y: -strip.from
                width: root.width
                height: root.height
                visible: root.pts.length > 1
                preferredRendererType: Shape.CurveRenderer

                ShapePath {
                    strokeColor: "transparent"
                    fillColor: Qt.rgba(strip.tint.r, strip.tint.g, strip.tint.b, 0.22)

                    PathPolyline {
                        path: root.pts.length > 1 ? [Qt.point(root.pts[0].x, root.height)].concat(root.pts).concat([Qt.point(root.width, root.height)]) : []
                    }
                }

                ShapePath {
                    strokeColor: strip.tint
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
    }

    Repeater {
        model: root.marks.filter(m => m.value >= root.minValue && m.value <= root.maxValue)

        Item {
            id: mark

            required property var modelData
            readonly property real lineY: root.lineY(modelData.value)

            anchors.fill: parent

            UiText {
                y: mark.lineY - Theme.graphLabelRoom
                height: Theme.graphLabelRoom - 2
                verticalAlignment: Text.AlignBottom
                visible: text !== ""
                text: mark.modelData.label || ""
                color: mark.modelData.labelColor || mark.modelData.color
                font.pixelSize: Theme.graphLabelSize
                tabular: true
            }

            Shape {
                anchors.fill: parent

                ShapePath {
                    strokeColor: mark.modelData.color
                    strokeWidth: 1
                    strokeStyle: ShapePath.DashLine
                    dashPattern: [3, 3]
                    fillColor: "transparent"
                    startX: 0
                    startY: mark.lineY

                    PathLine {
                        x: root.width
                        y: mark.lineY
                    }
                }
            }
        }
    }
}
