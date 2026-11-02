import QtQuick
import QtTest
import "../lib/menu.js" as Menu

TestCase {
    name: "Menu"

    function shape(entries) {
        return entries.map(e => e.isSeparator ? "-" : e.text).join(",");
    }

    function entries(spec) {
        return spec.split(",").map(t => t === "-" ? { isSeparator: true, text: "" } : { isSeparator: false, text: t });
    }

    function test_collapseSeparators_data() {
        return [
            { tag: "unchanged", input: "a,-,b", expected: "a,-,b" },
            { tag: "double collapses (blueman)", input: "a,-,-,b", expected: "a,-,b" },
            { tag: "leading dropped", input: "-,a,b", expected: "a,b" },
            { tag: "trailing dropped", input: "a,b,-,-", expected: "a,b" },
            { tag: "only separators", input: "-,-", expected: "" },
        ];
    }

    function test_collapseSeparators(data) {
        compare(shape(Menu.collapseSeparators(entries(data.input))), data.expected);
    }

    function test_collapseSeparators_empty() {
        compare(Menu.collapseSeparators([]).length, 0);
    }

    // Screen 1000 wide; parent card at x, 200 wide; submenu 300 wide.
    function test_cascade_data() {
        return [
            { tag: "fits right", parentX: 100, parentLeft: false, left: false, x: 300 },
            { tag: "no room right: left", parentX: 600, parentLeft: false, left: true, x: 300 },
            { tag: "parent went left: stays left", parentX: 400, parentLeft: true, left: true, x: 100 },
            { tag: "parent went left, no room left: back right", parentX: 200, parentLeft: true, left: false, x: 400 },
            { tag: "no room either side: right, slid", parentX: 250, parentWidth: 500, parentLeft: false, left: false, x: 700 },
            { tag: "parent left, no room either side: left, slid", parentX: 250, parentWidth: 500, parentLeft: true, left: true, x: 0 },
        ];
    }

    function test_cascade(data) {
        const c = Menu.cascade(data.parentX, data.parentWidth ?? 200, 300, 1000, data.parentLeft);
        compare(c.left, data.left, "left");
        compare(c.x, data.x, "x");
    }

    function test_dropX() {
        compare(Menu.dropX(100, 300, 1000), 100, "fits");
        compare(Menu.dropX(900, 300, 1000), 700, "slides left to fit");
        compare(Menu.dropX(-5, 300, 1000), 0);
    }
}
