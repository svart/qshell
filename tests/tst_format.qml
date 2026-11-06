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

    // Decimal prefixes, as network tools and browsers show transfer rates.
    function test_rate() {
        compare(Format.rate(0), "0 B/s");
        compare(Format.rate(999.4), "999 B/s");
        compare(Format.rate(1000), "1.0 kB/s");
        compare(Format.rate(1234), "1.2 kB/s");
        compare(Format.rate(56789000), "56.8 MB/s");
        compare(Format.rate(2.5e9), "2.5 GB/s");
    }

    function test_thresholdOptions() {
        compare(Format.thresholdOptions([70, 80, 90], 80, "%", 0, 100), [
            { key: "70", label: "70 %", enabled: true },
            { key: "80", label: "80 %", enabled: true },
            { key: "90", label: "90 %", enabled: true }
        ]);
    }

    function test_thresholdOptions_handValueAndBounds() {
        const o = Format.thresholdOptions([70, 80, 90], 83, "°C", 75, 85);
        compare(o.map(s => s.key), ["70", "80", "83", "90"], "a hand-set value shows in order");
        compare(o.map(s => s.enabled), [false, true, true, false]);
        compare(o[2].label, "83 °C");
    }
}
