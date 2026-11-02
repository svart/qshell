import QtQuick
import QtTest
import "../lib/format.js" as Format

TestCase {
    name: "Format"

    function test_percent_data() {
        return [
            {
                tag: "quarter",
                part: 1,
                total: 4,
                expected: 25
            },
            {
                tag: "rounds",
                part: 1,
                total: 3,
                expected: 33
            },
            {
                tag: "zero total",
                part: 5,
                total: 0,
                expected: 0
            },
            {
                tag: "negative total",
                part: 5,
                total: -1,
                expected: 0
            },
            {
                tag: "clamps high",
                part: 5,
                total: 4,
                expected: 100
            },
            {
                tag: "clamps low",
                part: -1,
                total: 4,
                expected: 0
            },
        ];
    }

    function test_percent(data) {
        compare(Format.percent(data.part, data.total), data.expected);
    }

    function test_render() {
        compare(Format.render("{icon} {volume}%", { icon: "I", volume: 42 }), "I 42%");
        compare(Format.render("{a}{a}", { a: "x" }), "xx", "every occurrence");
        compare(Format.render("{unknown} x", {}), "{unknown} x", "unknown fields stay");
        compare(Format.render("no fields", { a: 1 }), "no fields");
    }

    // waybar ALabel::getIcon: idx = percent / (100 / n) in integer math, clamped.
    function test_levelIcon_data() {
        const three = ["low", "mid", "high"];
        const ten = ["0", "1", "2", "3", "4", "5", "6", "7", "8", "9"];
        return [
            { tag: "3: 0", icons: three, percent: 0, expected: "low" },
            { tag: "3: 32", icons: three, percent: 32, expected: "low" },
            { tag: "3: 33", icons: three, percent: 33, expected: "mid" },
            { tag: "3: 65", icons: three, percent: 65, expected: "mid" },
            { tag: "3: 66", icons: three, percent: 66, expected: "high" },
            { tag: "3: 100", icons: three, percent: 100, expected: "high" },
            { tag: "3: over 100 clamps", icons: three, percent: 150, expected: "high" },
            { tag: "3: negative clamps", icons: three, percent: -5, expected: "low" },
            { tag: "10: 9", icons: ten, percent: 9, expected: "0" },
            { tag: "10: 10", icons: ten, percent: 10, expected: "1" },
            { tag: "10: 99", icons: ten, percent: 99, expected: "9" },
            { tag: "10: 100", icons: ten, percent: 100, expected: "9" },
            { tag: "empty", icons: [], percent: 50, expected: "" },
        ];
    }

    function test_levelIcon(data) {
        compare(Format.levelIcon(data.percent, data.icons), data.expected);
    }
}
