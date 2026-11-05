import QtQuick
import QtTest
import "../lib/appearance.js" as Appearance

TestCase {
    name: "Appearance"

    function test_isDark() {
        verify(Appearance.isDark("'prefer-dark'"));
        verify(Appearance.isDark("color-scheme: 'prefer-dark'"), "gsettings monitor line");
        verify(!Appearance.isDark("'default'"), "GNOME: no preference = light");
        verify(!Appearance.isDark("'prefer-light'"));
    }

    function test_isMode() {
        verify(Appearance.isMode("dark"));
        verify(Appearance.isMode("light"));
        verify(Appearance.isMode("auto"));
        verify(!Appearance.isMode("Dark"));
        verify(!Appearance.isMode(""));
        verify(!Appearance.isMode(undefined));
    }

    function test_stateRoundTrip() {
        compare(Appearance.parseState(Appearance.serializeState("light")), "light");
        compare(Appearance.parseState(Appearance.serializeState("auto")), "auto");
    }

    function test_parseStateRejects() {
        compare(Appearance.parseState(""), "", "missing file");
        compare(Appearance.parseState("{"), "", "broken JSON");
        compare(Appearance.parseState('{"version":2,"mode":"light"}'), "", "unknown version");
        compare(Appearance.parseState('{"version":1,"mode":"blue"}'), "", "unknown mode");
        compare(Appearance.parseState('null'), "");
    }
}
