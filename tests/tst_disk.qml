import QtQuick
import QtTest
import "../lib/disk.js" as Disk

TestCase {
    name: "Disk"

    // `df -B1 --output=size,used,file -- / /home`.
    readonly property string sample: "1B-blocks         Used File\n315889418240  95574413312 /\n684632686592 441733177344 /home\n"

    function test_parseDf() {
        const m = Disk.parseDf(sample);
        compare(m.length, 2);
        compare(m[0].mount, "/");
        compare(m[0].percent, 30);
        compare(m[1].mount, "/home");
        compare(m[1].percent, 64);
    }

    function test_folderWithSpaces() {
        const mounts = Disk.parseDf("1B-blocks Used File\n100 25 /tmp/a folder\n100 25 /tmp");
        compare(mounts.map(m => m.mount), ["/tmp/a folder", "/tmp"]);
    }

    function test_barPath() {
        compare(Disk.barPath(["/", "/home"], "/home"), "/home");
        compare(Disk.barPath(["/", "/home"], ""), "/");
        compare(Disk.barPath(["/home"], "/"), "/home");
        compare(Disk.barPath([], "/home"), "");
    }

    function test_garbage() {
        compare(Disk.parseDf("").length, 0);
        compare(Disk.parseDf("header\n/ x y\n").length, 0);
    }

    // /proc/diskstats on this laptop (2026-11-07), plus a second disk and
    // devices that would count the same bytes twice.
    readonly property string diskstats: [
        " 259       0 nvme0n1 153732 88032 12054024 25526 107537 105296 41659698 872385 0 117684 908395 0 0 0 0 5096 10482",
        " 259       1 nvme0n1p1 195 1957 12564 57 2 0 2 9 0 22 67 0 0 0 0 0 0",
        " 259       4 nvme0n1p4 114824 67437 8093698 18555 72700 82682 37367776 734244 0 53647 752800 0 0 0 0 0 0",
        "   8       0 sda 10 0 100 0 5 0 50 0 0 0 0 0 0 0 0 0 0",
        "   8       1 sda1 10 0 100 0 5 0 50 0 0 0 0 0 0 0 0 0 0",
        " 254       0 dm-0 1 0 999 0 1 0 999 0 0 0 0 0 0 0 0 0 0",
        "   7       0 loop0 1 0 999 0 1 0 999 0 0 0 0 0 0 0 0 0 0",
        " 252       0 zram0 1 0 999 0 1 0 999 0 0 0 0 0 0 0 0 0 0",
        "   9       0 md0 1 0 999 0 1 0 999 0 0 0 0 0 0 0 0 0 0",
        " 179       0 mmcblk0 1 0 2 0 1 0 4 0 0 0 0 0 0 0 0 0 0",
        " 179       1 mmcblk0p1 1 0 999 0 1 0 999 0 0 0 0 0 0 0 0 0 0"
    ].join("\n")

    function test_diskstatsBytes() {
        // Sectors are 512 bytes, whatever the disk's own sector size.
        compare(Disk.diskstatsBytes(diskstats), {
            devices: "nvme0n1 sda mmcblk0",
            read: (12054024 + 100 + 2) * 512,
            written: (41659698 + 50 + 4) * 512
        });
        compare(Disk.diskstatsBytes(""), { devices: "", read: 0, written: 0 });
    }

    function test_rate() {
        const a = { devices: "nvme0n1", time: 1000, read: 3000, written: 500 };
        compare(Disk.rate(a, { devices: "nvme0n1", time: 3000, read: 5000, written: 700 }), { read: 1000, written: 100 }, "bytes per second");
        compare(Disk.rate(null, a), { read: 0, written: 0 }, "first sample");
        compare(Disk.rate(a, { devices: "nvme0n1 sda", time: 3000, read: 9000, written: 9000 }), { read: 0, written: 0 }, "disk added");
        compare(Disk.rate(a, { devices: "nvme0n1", time: 3000, read: 10, written: 10 }), { read: 0, written: 0 }, "counters went back");
        compare(Disk.rate(a, { devices: "nvme0n1", time: 1000, read: 5000, written: 700 }), { read: 0, written: 0 }, "no time passed");
    }
}
