import QtQuick
import QtTest
import "../lib/iconpaths.js" as Icons

TestCase {
    name: "IconPaths"

    function test_everyIconHasPathData() {
        for (const name of Icons.names()) {
            const p = Icons.paths(name);
            verify(p.stroke !== "" || p.fill !== "", name);
            verify(/^[MmLlHhVvCcSsQqTtAaZz0-9 .,-]*$/.test(p.stroke + p.fill), name + ": only SVG path syntax");
        }
    }

    function test_unknown() {
        compare(Icons.paths("nope").stroke, "");
        compare(Icons.paths("nope").fill, "");
    }

    function test_wifiIcon() {
        compare(Icons.wifiIcon(93), "wifi");
        compare(Icons.wifiIcon(50), "wifi-2");
        compare(Icons.wifiIcon(10), "wifi-1");
    }

    function test_volumeIcon() {
        compare(Icons.volumeIcon(45, true), "volume-mute");
        compare(Icons.volumeIcon(0, false), "volume-mute");
        compare(Icons.volumeIcon(20, false), "volume-0");
        compare(Icons.volumeIcon(45, false), "volume-1");
        compare(Icons.volumeIcon(90, false), "volume-2");
    }
}
