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

    function test_folderOf() {
        compare(Wallpaper.folderOf("/home/u/Pictures/walls/a.jpg"), "/home/u/Pictures/walls");
        compare(Wallpaper.folderOf("/a.jpg"), "/");
        compare(Wallpaper.folderOf(""), "");
    }

    function test_fileUri() {
        compare(Wallpaper.fileUri("/home/u/Pictures/walls/a b.jpg"), "file:///home/u/Pictures/walls/a%20b.jpg");
    }

    function test_thumbnails() {
        // Names as in the freedesktop thumbnail spec (md5 of the file URI),
        // checked against Python's hashlib.
        compare(Wallpaper.thumbnails("/home/u/Pictures/walls/a b.jpg", "/home/u/.cache"), ["file:///home/u/.cache/thumbnails/x-large/06f4d5cfb067ae8ac8ae4a3e5037ade0.png", "file:///home/u/.cache/thumbnails/large/06f4d5cfb067ae8ac8ae4a3e5037ade0.png"]);
        compare(Wallpaper.thumbnails("/home/u/Pictures/walls/plain.png", "/c")[1], "file:///c/thumbnails/large/b5b6543b09611ae80b4e162890e271ec.png");
    }

    function test_state() {
        compare(Wallpaper.parseState(Wallpaper.serializeState("/w/a.jpg")), "/w/a.jpg");
        compare(Wallpaper.parseState(""), "");
        compare(Wallpaper.parseState("{broken"), "");
        compare(Wallpaper.parseState(JSON.stringify({ version: 1, path: 3 })), "");
    }
}
