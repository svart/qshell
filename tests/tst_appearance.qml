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
        verify(!Appearance.isMode("auto"), "the system setting is the mode; no auto");
        verify(!Appearance.isMode("Dark"));
        verify(!Appearance.isMode(""));
        verify(!Appearance.isMode(undefined));
    }

    function test_colorScheme() {
        compare(Appearance.colorScheme("dark"), "prefer-dark");
        compare(Appearance.colorScheme("light"), "default");
        verify(Appearance.isDark(Appearance.colorScheme("dark")), "round trip");
        verify(!Appearance.isDark(Appearance.colorScheme("light")));
    }
}
