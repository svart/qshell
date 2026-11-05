import QtQuick
import QtTest
import "../lib/lock.js" as Lock

TestCase {
    name: "Lock"

    readonly property var all: ({
            background: "wallpaper",
            color: "000000",
            showKeyboardLayout: true,
            showFailedAttempts: true,
            showCapsLock: true,
            ignoreEmptyPassword: true
        })

    function lines(text) {
        return text.split("\n").filter(l => l !== "" && !l.startsWith("#"));
    }

    function test_wallpaper() {
        compare(lines(Lock.swaylockConfig(all, "/home/u/walls/a b.jpg")), ["color=000000", "image=/home/u/walls/a b.jpg", "scaling=fill", "show-keyboard-layout", "show-failed-attempts", "indicator-caps-lock", "ignore-empty-password"]);
    }

    function test_color() {
        const lock = Object.assign({}, all, { background: "color", color: "1e1e22", showKeyboardLayout: false, showFailedAttempts: false, showCapsLock: false, ignoreEmptyPassword: false });
        compare(lines(Lock.swaylockConfig(lock, "/w.jpg")), ["color=1e1e22"]);
    }

    function test_noUsableWallpaper() {
        compare(lines(Lock.swaylockConfig(all, ""))[1], "show-keyboard-layout", "no path: color only");
        compare(lines(Lock.swaylockConfig(all, "/a\nb.jpg"))[1], "show-keyboard-layout", "a newline would break the file");
        compare(lines(Lock.swaylockConfig(all, "/a:b.jpg"))[1], "show-keyboard-layout", "swaylock reads a: as an output name");
    }

    function test_generatedMark() {
        verify(Lock.isGenerated(Lock.swaylockConfig(all, "/w.jpg")));
        verify(!Lock.isGenerated("color=000000\n"), "a hand-written file");
        verify(!Lock.isGenerated(""));
    }
}
