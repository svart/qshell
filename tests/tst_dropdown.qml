import QtQuick
import QtTest
import "../lib/dropdown.js" as Dropdown

TestCase {
    name: "Dropdown"

    // Screen 1000 wide, margin 4, room 24 (fillet 8 + corner 16), panel 400.
    function test_place_data() {
        return [
            { tag: "centered", tabX: 450, tabW: 100, x: 300, left: false, right: false },
            { tag: "odd width rounds", tabX: 451, tabW: 99, x: 301, left: false, right: false },
            { tag: "slid in from the right, room left", tabX: 850, tabW: 100, x: 596, left: false, right: false },
            { tag: "right edge: flush right", tabX: 900, tabW: 96, x: 596, left: false, right: true },
            { tag: "near right edge: snaps flush right", tabX: 880, tabW: 100, x: 580, left: false, right: true },
            { tag: "left edge: flush left", tabX: 4, tabW: 60, x: 4, left: true, right: false },
            { tag: "near left edge: snaps flush left", tabX: 10, tabW: 60, x: 10, left: true, right: false },
            { tag: "exactly room on the left", tabX: 28, tabW: 60, x: 4, left: false, right: false },
        ];
    }

    function test_place(data) {
        const p = Dropdown.place(data.tabX, data.tabW, 400, 1000, 4, 24);
        compare(p.x, data.x);
        compare(p.leftFlush, data.left);
        compare(p.rightFlush, data.right);
    }

    function test_place_panel_as_narrow_as_tab() {
        const p = Dropdown.place(450, 100, 100, 1000, 4, 24);
        compare(p.x, 450);
        verify(p.leftFlush && p.rightFlush);
    }

    function test_sheetPath() {
        compare(Dropdown.sheetPath(100, 50, 10, false, false),
                "M 10.5 0 A 10 10 0 0 0 0.5 10 L 0.5 39.5 A 10 10 0 0 0 10.5 49.5 L 89.5 49.5 A 10 10 0 0 0 99.5 39.5 L 99.5 10 A 10 10 0 0 0 89.5 0");
        compare(Dropdown.sheetPath(100, 50, 10, true, true),
                "M 0.5 0 L 0.5 39.5 A 10 10 0 0 0 10.5 49.5 L 89.5 49.5 A 10 10 0 0 0 99.5 39.5 L 99.5 0");
    }

    function test_tabPath() {
        compare(Dropdown.tabPath(40, 33, 8, 8, false, false, false),
                "M 0 32.5 L 0.5 32.5 A 8 8 0 0 0 8.5 24.5 L 8.5 8.5 A 8 8 0 0 1 16.5 0.5 L 39.5 0.5 A 8 8 0 0 1 47.5 8.5 L 47.5 24.5 A 8 8 0 0 0 55.5 32.5 L 56 32.5");
        compare(Dropdown.tabPath(40, 33, 8, 8, true, true, true),
                "M 8.5 33 L 8.5 8.5 A 8 8 0 0 1 16.5 0.5 L 39.5 0.5 A 8 8 0 0 1 47.5 8.5 L 47.5 33 L 47.5 33 L 8.5 33 Z");
    }
}
