import QtQuick
import QtTest
import "../lib/osd.js" as Osd

TestCase {
    name: "Osd"

    function test_volumeIcon_data() {
        return [
            { tag: "muted wins", percent: 80, muted: true, expected: "audio-volume-muted" },
            { tag: "zero", percent: 0, muted: false, expected: "audio-volume-muted" },
            { tag: "low", percent: 20, muted: false, expected: "audio-volume-low" },
            { tag: "medium", percent: 50, muted: false, expected: "audio-volume-medium" },
            { tag: "high", percent: 100, muted: false, expected: "audio-volume-high" },
            { tag: "over 100 (pactl allows it)", percent: 115, muted: false, expected: "audio-volume-overamplified" },
        ];
    }

    function test_volumeIcon(data) {
        compare(Osd.volumeIcon(data.percent, data.muted), data.expected);
    }

    function test_micIcon() {
        compare(Osd.micIcon(true), "microphone-sensitivity-muted");
        compare(Osd.micIcon(false), "microphone-sensitivity-high");
    }

    function test_fraction() {
        compare(Osd.fraction(50), 0.5);
        compare(Osd.fraction(150), 1, "bar full above 100%");
        compare(Osd.fraction(-3), 0);
    }
}
