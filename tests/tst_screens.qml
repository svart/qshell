import QtQuick
import QtTest
import "../lib/screens.js" as Screens

TestCase {
    name: "Screens"

    readonly property var laptop: ({ name: "eDP-1" })
    readonly property var external: ({ name: "DP-1" })

    function test_onScreen() {
        verify(Screens.onScreen([laptop], laptop));
        verify(Screens.onScreen([external, laptop], laptop));
        verify(!Screens.onScreen([external], laptop));
        verify(Screens.onScreen([], laptop), "no output yet: shown everywhere");
    }
}
