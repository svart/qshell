pragma ComponentBehavior: Bound
// A filled line graph of recent values (newest at the right), drawn with
// QtQuick.Shapes; `capacity` samples span the width. One series (`values`,
// `color`) or several (`series`), on one scale. Set `filled: false` for lines only.
//
// Fixed scale (minValue..maxValue): optional thin solid `guides`.
//
// `autoScale`: the top follows the history, at least `floor`, and a dashed
// line marks the highest value with `peakText`; none on a flat graph
// (GraphLib.peakLine). The part of the graph above one of `thresholds` is
// drawn in its color, and so is the line once the peak reached it. The
// line sits at Theme.graphPeak of the height and its text below it, in the
// first clear spot from the left (GraphLib.labelSpot); with no clear spot
// the scale drops to leave room for the text above.
import QtQuick
import QtQuick.Shapes
import qs
import "../lib/graph.js" as GraphLib

Item {
    id: root

    property var values: []
    property color color: Theme.accent
    // [{ values, color }]
    property var series: [
        {
            values: values,
            color: color
        }
    ]
    property real minValue: 0
    property real maxValue: 100
    property int capacity: 60
    property var guides: []
    property bool filled: true

    property bool autoScale: false
    property real floor: 0
    // [{ name, value, color }]
    property var thresholds: []
    property string peakText: ""

    readonly property var allValues: series.map(s => s.values)
    readonly property real labelWidth: labelMetrics.advanceWidth + 2
    readonly property real peak: GraphLib.peak(allValues)

    // Autoscale: try the highest scale with the text under the line; only
    // when that fails, a lower one with room above. Decided on the highest
    // scale alone, so the choice cannot flip back and forth.
    readonly property real highTop: GraphLib.scaleMax(allValues, minValue, floor, Theme.graphPeak)
    readonly property var highLine: autoScale ? GraphLib.peakLine(allValues, minValue, highTop, height, thresholds, Theme.graphLineGap) : null
    readonly property real labelX: {
        if (!highLine || peakText === "")
            return -1;
        const curves = allValues.map(v => GraphLib.points(v, minValue, highTop, width, height, capacity));
        return GraphLib.labelSpot(curves, lineY(highLine.value, highTop), labelWidth, Theme.graphLabelRoom, width, height, 4);
    }
    readonly property bool labelAbove: highLine !== null && peakText !== "" && labelX < 0
    readonly property real scaleTop: !autoScale ? maxValue : labelAbove ? GraphLib.scaleMax(allValues, minValue, floor, GraphLib.fillBelowLabel(height, Theme.graphLabelRoom, Theme.graphPeak)) : highTop

    // { value, level } or null.
    readonly property var line: autoScale ? (labelAbove ? GraphLib.peakLine(allValues, minValue, scaleTop, height, thresholds, Theme.graphLineGap) : highLine) : null
    readonly property var bands: thresholds.map(t => ({
                value: t.value,
                color: t.color
            }))

    // A 1 px line kept inside the box.
    function lineY(value, top) {
        return Math.max(0.5, Math.min(height - 0.5, GraphLib.valueY(value, minValue, top, height)));
    }

    function levelColor(level, normal) {
        const t = thresholds.find(t => t.name === level);
        return t ? t.color : normal;
    }

    implicitHeight: Theme.graphHeight

    TextMetrics {
        id: labelMetrics
        font.family: Theme.uiFontFamily
        font.pixelSize: Theme.graphLabelSize
        text: root.peakText
    }

    Repeater {
        model: root.guides

        Rectangle {
            required property real modelData

            y: Math.max(0, Math.min(root.height - 1, root.lineY(modelData, root.scaleTop) - 0.5))
            width: root.width
            height: 1
            color: Theme.graphGuide
        }
    }

    Repeater {
        model: root.series

        Item {
            id: plot

            required property var modelData
            readonly property var pts: GraphLib.points(modelData.values, root.minValue, root.scaleTop, root.width, root.height, root.capacity).map(p => Qt.point(p[0], p[1]))

            anchors.fill: parent

            // The series once per color strip, each copy clipped to its
            // strip. The outer strips reach 2 px past the box so the line is
            // not cut there.
            Repeater {
                model: GraphLib.bandLayers(root.bands, plot.modelData.color, root.minValue, root.scaleTop, root.height)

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
                        visible: plot.pts.length > 1
                        preferredRendererType: Shape.CurveRenderer

                        ShapePath {
                            strokeColor: "transparent"
                            fillColor: root.filled ? Qt.rgba(strip.tint.r, strip.tint.g, strip.tint.b, 0.22) : "transparent"

                            PathPolyline {
                                path: root.filled && plot.pts.length > 1 ? [Qt.point(plot.pts[0].x, root.height)].concat(plot.pts).concat([Qt.point(root.width, root.height)]) : []
                            }
                        }

                        ShapePath {
                            strokeColor: strip.tint
                            strokeWidth: 2
                            fillColor: "transparent"
                            joinStyle: ShapePath.RoundJoin
                            capStyle: ShapePath.RoundCap

                            PathPolyline {
                                path: plot.pts
                            }
                        }
                    }
                }
            }
        }
    }

    Item {
        id: mark

        readonly property real lineY: root.line ? root.lineY(root.line.value, root.scaleTop) : 0
        readonly property string level: root.line ? root.line.level : ""

        anchors.fill: parent
        visible: root.line !== null

        UiText {
            x: root.labelAbove ? 0 : root.labelX
            y: root.labelAbove ? mark.lineY - Theme.graphLabelRoom : mark.lineY + 2
            height: Theme.graphLabelRoom - 2
            verticalAlignment: root.labelAbove ? Text.AlignBottom : Text.AlignTop
            visible: root.peakText !== ""
            text: root.peakText
            color: root.levelColor(mark.level, Theme.textSecondary)
            font.pixelSize: Theme.graphLabelSize
            tabular: true
        }

        Shape {
            anchors.fill: parent

            ShapePath {
                strokeColor: root.levelColor(mark.level, Theme.graphGuide)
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
