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
}
