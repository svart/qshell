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

    function test_glassAlpha_data() {
        return [
            { tag: "default keeps the look", base: 0.55, level: 50, want: 0.55 },
            { tag: "0 is clear", base: 0.55, level: 0, want: 0 },
            { tag: "100 is solid", base: 0.42, level: 100, want: 1 },
            { tag: "halfway down", base: 0.6, level: 25, want: 0.3 },
            { tag: "halfway up", base: 0.6, level: 75, want: 0.8 }
        ];
    }

    function test_glassAlpha(data) {
        fuzzyCompare(Appearance.glassAlpha(data.base, data.level), data.want, 1e-9);
    }

    function test_glassAlphaKeepsOrder() {
        // The dropdown tab (Theme.panelTab) needs the panel at least as
        // opaque as the bar at every level.
        for (let level = 0; level <= 100; level += 5)
            verify(Appearance.glassAlpha(0.62, level) >= Appearance.glassAlpha(0.55, level), "level " + level);
    }
}
