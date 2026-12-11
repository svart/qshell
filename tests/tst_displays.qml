import QtQuick
import QtTest
import "../lib/displays.js" as Displays

TestCase {
    name: "Displays"

    function test_barSelectionAcrossDockChanges() {
        const laptop = { name: "eDP-1" };
        const left = { name: "DP-8", model: "Display", serial: "left" };
        const right = { name: "DP-9", model: "Display", serial: "right" };
        const saved = [{ name: "DP-7", model: "Display", serial: "left" }, { name: "DP-9" }];
        const connected = [laptop, left, right];
        const choose = (monitors, selection) =>
            Displays.barMonitors(monitors, selection.map(monitor => Displays.findMonitor(monitor, monitors)?.name));

        compare(Displays.barMonitors(connected, null), connected);
        compare(choose(connected, saved), [left, right]);
        compare(choose([laptop, right], saved), [right]);
        compare(choose([laptop], saved), [laptop]);
        compare(choose([], saved), []);
        compare(choose(connected, saved), [left, right]);
        compare(choose(connected, []), [laptop]);
    }

    function test_barSelectionWithDuplicateMatches() {
        const laptop = { name: "eDP-1" };
        const external = { name: "DP-1" };
        compare(Displays.barMonitors([laptop, external], ["DP-1", "DP-1"]), [external]);
    }
}
