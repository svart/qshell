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

    // Bytes in, bits out, with decimal prefixes, as link speeds are given.
    function test_bitRate() {
        compare(Format.bitRate(0), "0 bit/s");
        compare(Format.bitRate(124.9), "999 bit/s");
        compare(Format.bitRate(124.95), "1.0 kbit/s");
        compare(Format.bitRate(125), "1.0 kbit/s");
        compare(Format.bitRate(1234), "9.9 kbit/s");
        compare(Format.bitRate(7098625), "56.8 Mbit/s");
        compare(Format.bitRate(124999), "1.0 Mbit/s");
        compare(Format.bitRate(125000), "1.0 Mbit/s");
        compare(Format.bitRate(312.5e6), "2.5 Gbit/s");
    }

    // Disk speeds stay in bytes, as disk tools show them.
    function test_byteRate() {
        compare(Format.byteRate(0), "0 B/s");
        compare(Format.byteRate(999.4), "999 B/s");
        compare(Format.byteRate(999.6), "1.0 kB/s");
        compare(Format.byteRate(56789000), "56.8 MB/s");
        compare(Format.byteRate(2.5e9), "2.5 GB/s");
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
