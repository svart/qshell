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
}
