import QtQuick
import QtTest
import "../lib/disk.js" as Disk

TestCase {
    name: "Disk"

    // `df -B1 --output=target,size,used / /home` on this laptop (2026-11-02).
    readonly property string sample: "Mounted on        1B-blocks         Used\n/              315889418240  95574413312\n/home          684632686592 441733177344\n"

    function test_parseDf() {
        const m = Disk.parseDf(sample);
        compare(m.length, 2);
        compare(m[0].mount, "/");
        compare(m[0].percent, 30);
        compare(m[1].mount, "/home");
        compare(m[1].percent, 64);
    }

    function test_fullest() {
        compare(Disk.fullest(Disk.parseDf(sample)).mount, "/home");
        compare(Disk.fullest([]), null);
    }

    function test_garbage() {
        compare(Disk.parseDf("").length, 0);
        compare(Disk.parseDf("header\n/ x y\n").length, 0);
    }
}
