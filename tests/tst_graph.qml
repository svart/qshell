import QtQuick
import QtTest
import "../lib/graph.js" as Graph

TestCase {
    name: "Graph"

    function test_push() {
        compare(Graph.push([1, 2], 3, 5), [1, 2, 3]);
        compare(Graph.push([1, 2, 3], 4, 3), [2, 3, 4], "keeps the last max");
        compare(Graph.push([], 7, 3), [7]);
    }

    function test_points() {
        // 3 values in a capacity of 5 over width 100: x = 50, 75, 100.
        const p = Graph.points([0, 50, 100], 0, 100, 100, 40, 5);
        compare(p, [[50, 40], [75, 20], [100, 0]]);
    }

    function test_points_clamp() {
        const p = Graph.points([-10, 150], 20, 100, 10, 10, 2);
        compare(p, [[0, 10], [10, 0]]);
    }

    function test_points_empty() {
        compare(Graph.points([], 0, 100, 100, 40, 5), []);
    }

    function test_valueY() {
        compare(Graph.valueY(20, 20, 100, 40), 40, "min at the bottom");
        compare(Graph.valueY(60, 20, 100, 40), 20);
        compare(Graph.valueY(100, 20, 100, 40), 0, "max at the top");
        compare(Graph.valueY(150, 20, 100, 40), 0, "clamped");
    }

    function test_peak() {
        compare(Graph.peak([[1, 5], [3]]), 5, "largest value of any series");
        compare(Graph.peak([[], []]), 0, "empty");
    }

    // Strips of a 100 px graph over 20..100, one per color, bottom first.
    function test_bandLayers() {
        compare(Graph.bandLayers([{ value: 80, color: "red" }, { value: 60, color: "yellow" }], "blue", 20, 100, 100), [
            { top: 50, bottom: 100, color: "blue" },
            { top: 25, bottom: 50, color: "yellow" },
            { top: 0, bottom: 25, color: "red" }
        ], "sorted by value");
        compare(Graph.bandLayers([], "blue", 20, 100, 100), [{ top: 0, bottom: 100, color: "blue" }], "no bands");
        compare(Graph.bandLayers([{ value: 120, color: "red" }], "blue", 20, 100, 100), [
            { top: 0, bottom: 100, color: "blue" },
            { top: 0, bottom: 0, color: "red" }
        ], "band over the scale is empty");
    }

    function test_fillBelowLabel() {
        compare(Graph.fillBelowLabel(48, 16, 0.95), 32 / 48, "room for the label wins");
        compare(Graph.fillBelowLabel(400, 16, 0.95), 0.95, "tall graph keeps the fill");
    }

    // A 100 px graph over 0..100: 1 px per unit; lines closer than 5 px go.
    readonly property var levels: [{ name: "warning", value: 70 }, { name: "critical", value: 80 }]

    function test_markLines_peak() {
        compare(Graph.markLines([[10, 50], [30]], 0, 100, 100, [], 5), [{ value: 50, level: "", peak: true }]);
        compare(Graph.markLines([[48, 50, 52]], 0, 100, 100, [], 5), [], "flat: the line would lie on the curve");
        compare(Graph.markLines([[0, 0], [0]], 0, 100, 100, [], 5), [], "all zero");
        compare(Graph.markLines([[], []], 0, 100, 100, [], 5), [], "no data");
    }

    function test_markLines_thresholds() {
        compare(Graph.markLines([[40, 60]], 0, 100, 100, levels, 5), [{ value: 60, level: "", peak: true }], "none reached: none shown");
        compare(Graph.markLines([[40, 76]], 0, 100, 100, levels, 5), [
            { value: 70, level: "warning", peak: false },
            { value: 76, level: "warning", peak: true }
        ], "the reached one, under the peak");
        compare(Graph.markLines([[40, 95]], 0, 100, 100, levels, 5), [
            { value: 80, level: "critical", peak: false },
            { value: 95, level: "critical", peak: true }
        ], "only the highest reached");
        compare(Graph.markLines([[40, 82]], 0, 100, 100, levels, 5), [{ value: 82, level: "critical", peak: true }], "too close to the peak line");
        compare(Graph.markLines([[90, 92]], 0, 100, 100, levels, 5), [{ value: 80, level: "critical", peak: false }], "flat over a threshold keeps the threshold");
    }

    function test_curveTop() {
        const pts = [[0, 40], [50, 10], [100, 30]];
        compare(Graph.curveTop(pts, 0, 25), 25, "interpolated at the edge");
        compare(Graph.curveTop(pts, 40, 60), 10, "a point inside");
        compare(Graph.curveTop([[60, 5], [100, 5]], 0, 30), Infinity, "no curve there");
    }

    // A 100 x 48 graph, the line at y 3, a 30 x 16 label: its box spans
    // y 5..19 and the curve (2 px stroke) must stay below 20.
    function test_labelSpot() {
        compare(Graph.labelSpot([[[0, 40], [50, 40], [100, 5]]], 3, 30, 16, 100, 48, 4), 0, "left by default");
        compare(Graph.labelSpot([[[0, 5], [30, 5], [60, 40], [100, 40]]], 3, 30, 16, 100, 48, 4), 44, "first clear spot to the right");
        compare(Graph.labelSpot([[[0, 40], [100, 40]], [[0, 5], [20, 5], [40, 40]]], 3, 30, 16, 100, 48, 4), 32, "every series counts");
        compare(Graph.labelSpot([[[60, 5], [100, 5]]], 3, 30, 16, 100, 48, 4), 0, "no history yet on the left");
        compare(Graph.labelSpot([[[0, 5], [100, 6]]], 3, 30, 16, 100, 48, 4), -1, "no clear spot");
        compare(Graph.labelSpot([[[0, 47], [100, 47]]], 40, 30, 16, 100, 48, 4), -1, "no room under the line");
    }

    function test_scaleMax() {
        compare(Graph.scaleMax([[1, 95], [30]], 0, 10, 0.95), 100, "largest value of any series at 95 %");
        compare(Graph.scaleMax([[39]], 20, 30, 0.95), 40, "over the bottom of the scale");
        compare(Graph.scaleMax([[1], [0]], 0, 10, 0.95), 10, "floor");
        compare(Graph.scaleMax([[], []], 0, 10, 0.95), 10, "empty");
    }
}
