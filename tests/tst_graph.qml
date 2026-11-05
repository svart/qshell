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

    function test_scaleMax() {
        compare(Graph.scaleMax([[1, 5], [3]], 2), 5, "largest value of any series");
        compare(Graph.scaleMax([[1], [0]], 10), 10, "floor");
        compare(Graph.scaleMax([[], []], 10), 10, "empty");
    }
}
