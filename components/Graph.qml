pragma ComponentBehavior: Bound
// A filled line graph of recent values (newest at the right), drawn with
// QtQuick.Shapes; `capacity` samples span the width. One series (`values`,
// `color`) or several (`series`), on one scale.
//
// Fixed scale (minValue..maxValue): optional thin solid `guides`.
//
// `autoScale`: the top follows the history, at least `floor`, and a dashed
// line marks the highest value with `peakText`. Which lines show
// (GraphLib.markLines): none on a flat graph, and of `thresholds` only the
// highest one reached. The part of the graph above a threshold is drawn in
// its color. The line sits at Theme.graphPeak of the height and its text
// below it, in the first clear spot from the left (GraphLib.labelSpot);
// with no clear spot the scale drops to leave room for the text above. A
// threshold line through the text has a gap there.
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
    readonly property var highLines: autoScale ? GraphLib.markLines(allValues, minValue, highTop, height, thresholds, Theme.graphLineGap) : []
    readonly property var highPeakLine: highLines.find(l => l.peak) || null
    readonly property real labelX: {
        if (!highPeakLine || peakText === "")
            return -1;
        const curves = allValues.map(v => GraphLib.points(v, minValue, highTop, width, height, capacity));
        return GraphLib.labelSpot(curves, lineY(highPeakLine.value, highTop), labelWidth, Theme.graphLabelRoom, width, height, 4);
    }
    readonly property bool labelAbove: highPeakLine !== null && peakText !== "" && labelX < 0
    readonly property real scaleTop: !autoScale ? maxValue : labelAbove ? GraphLib.scaleMax(allValues, minValue, floor, GraphLib.fillBelowLabel(height, Theme.graphLabelRoom, Theme.graphPeak)) : highTop

    readonly property var lines: autoScale ? (labelAbove ? GraphLib.markLines(allValues, minValue, scaleTop, height, thresholds, Theme.graphLineGap) : highLines) : []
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
                            fillColor: Qt.rgba(strip.tint.r, strip.tint.g, strip.tint.b, 0.22)

                            PathPolyline {
                                path: plot.pts.length > 1 ? [Qt.point(plot.pts[0].x, root.height)].concat(plot.pts).concat([Qt.point(root.width, root.height)]) : []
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

    Repeater {
        model: root.lines

        Item {
            id: mark

            required property var modelData
            readonly property real lineY: root.lineY(modelData.value, root.scaleTop)
            readonly property real peakLineY: root.lines.filter(l => l.peak).map(l => root.lineY(l.value, root.scaleTop))[0] ?? -1
            // A threshold line through the text under the peak line.
            readonly property bool throughText: !modelData.peak && root.peakText !== "" && !root.labelAbove && peakLineY >= 0 && lineY > peakLineY && lineY < peakLineY + Theme.graphLabelRoom + 1
            readonly property real gapFrom: throughText ? Math.max(0, root.labelX - 3) : root.width
            readonly property real gapTo: throughText ? Math.min(root.width, root.labelX + root.labelWidth + 3) : root.width

            anchors.fill: parent

            UiText {
                x: root.labelAbove ? 0 : root.labelX
                y: root.labelAbove ? mark.lineY - Theme.graphLabelRoom : mark.lineY + 2
                height: Theme.graphLabelRoom - 2
                verticalAlignment: root.labelAbove ? Text.AlignBottom : Text.AlignTop
                visible: mark.modelData.peak && root.peakText !== ""
                text: root.peakText
                color: root.levelColor(mark.modelData.level, Theme.textSecondary)
                font.pixelSize: Theme.graphLabelSize
                tabular: true
            }

            Shape {
                anchors.fill: parent

                ShapePath {
                    strokeColor: root.levelColor(mark.modelData.level, Theme.graphGuide)
                    strokeWidth: 1
                    strokeStyle: ShapePath.DashLine
                    dashPattern: [3, 3]
                    fillColor: "transparent"
                    startX: 0
                    startY: mark.lineY

                    PathLine {
                        x: mark.gapFrom
                        y: mark.lineY
                    }

                    PathMove {
                        x: mark.gapTo
                        y: mark.lineY
                    }

                    PathLine {
                        x: root.width
                        y: mark.lineY
                    }
                }
            }
        }
    }
}
