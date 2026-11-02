import QtQuick
import QtTest
import "../lib/wallpaper.js" as Wallpaper

TestCase {
    name: "Wallpaper"

    function test_expandPath() {
        compare(Wallpaper.expandPath("~/Pictures/a.jpg", "/home/u"), "/home/u/Pictures/a.jpg");
        compare(Wallpaper.expandPath("/abs/b.png", "/home/u"), "/abs/b.png");
        compare(Wallpaper.expandPath("file:///abs/c.png", "/home/u"), "/abs/c.png");
        compare(Wallpaper.expandPath("  ~/d.jpg \n", "/home/u"), "/home/u/d.jpg", "trimmed");
        compare(Wallpaper.expandPath("relative.jpg", "/home/u"), "", "relative paths are refused");
        compare(Wallpaper.expandPath("", "/home/u"), "");
    }

    function test_state() {
        compare(Wallpaper.parseState(Wallpaper.serializeState("/w/a.jpg")), "/w/a.jpg");
        compare(Wallpaper.parseState(""), "");
        compare(Wallpaper.parseState("{broken"), "");
        compare(Wallpaper.parseState(JSON.stringify({ version: 1, path: 3 })), "");
    }
}
