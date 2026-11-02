import QtQuick
import QtTest
import "../lib/format.js" as Format

TestCase {
    name: "Format"

    function test_render() {
        compare(Format.render("{icon} {volume}%", { icon: "I", volume: 42 }), "I 42%");
        compare(Format.render("{a}{a}", { a: "x" }), "xx", "every occurrence");
        compare(Format.render("{unknown} x", {}), "{unknown} x", "unknown fields stay");
        compare(Format.render("no fields", { a: 1 }), "no fields");
    }

    // waybar getState for "high is bad" states (disk): largest threshold reached.
    function test_stateAtLeast() {
        const states = { warning: 80, critical: 90 };
        compare(Format.stateAtLeast(64, states), "");
        compare(Format.stateAtLeast(80, states), "warning");
        compare(Format.stateAtLeast(89, states), "warning");
        compare(Format.stateAtLeast(90, states), "critical");
        compare(Format.stateAtLeast(100, states), "critical");
    }
}
