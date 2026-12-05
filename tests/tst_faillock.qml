import QtQuick
import QtTest
import "../lib/faillock.js" as Faillock

TestCase {
    name: "Faillock"

    function test_confDefaults() {
        const c = Faillock.parseConf("# deny = 3\n# unlock_time = 600\n");
        compare(c.deny, 3);
        compare(c.unlockTime, 600);
        compare(c.failInterval, 900);
    }

    function test_confValues() {
        const c = Faillock.parseConf("deny = 5\n  unlock_time=120 \n# fail_interval = 1\nfail_interval = 300\n");
        compare(c.deny, 5);
        compare(c.unlockTime, 120);
        compare(c.failInterval, 300);
    }

    function test_confNeverUnlock() {
        compare(Faillock.parseConf("unlock_time = never\n").unlockTime, 0);
    }

    readonly property string tally: "example:\nWhen                Type  Source                                           Valid\n" + "2026-11-05 16:20:00 SVC   login                                                V\n" + "2026-11-05 16:24:26 SVC   login                                                V\n" + "2026-11-05 16:10:00 TTY   /dev/tty1                                            I\n"

    function test_parseTally() {
        const f = Faillock.parseTally(tally);
        compare(f.length, 2, "only valid records");
        compare(f[1], new Date(2026, 10, 5, 16, 24, 26).getTime());
        compare(Faillock.parseTally("example:\nWhen Type Source Valid\n").length, 0);
        compare(Faillock.parseTally("").length, 0);
    }

    readonly property var conf: ({ deny: 5, unlockTime: 600, failInterval: 900 })

    function test_statusLeft() {
        const t0 = new Date(2026, 10, 5, 16, 0, 0).getTime();
        compare(Faillock.status([], conf, t0).left, 5);
        const s = Faillock.status([t0 - 60000, t0 - 30000], conf, t0);
        compare(s.left, 3);
        compare(s.lockedUntil, 0);
    }

    function test_statusOldFailuresDoNotCount() {
        const t0 = new Date(2026, 10, 5, 16, 0, 0).getTime();
        compare(Faillock.status([t0 - 901000, t0 - 1000], conf, t0).left, 4, "older than fail_interval");
    }

    function test_statusLocked() {
        const t0 = new Date(2026, 10, 5, 16, 0, 0).getTime();
        const f = [1, 2, 3, 4, 5].map(i => t0 - 100000 + i * 1000);
        const s = Faillock.status(f, conf, t0);
        compare(s.left, 0);
        compare(s.lockedUntil, f[4] + 600000);
        compare(Faillock.status(f, conf, f[4] + 600000).lockedUntil, 0, "unlock_time passed");
    }

    function test_statusNeverUnlocks() {
        const t0 = new Date(2026, 10, 5, 16, 0, 0).getTime();
        const f = [1, 2, 3].map(i => t0 - i * 1000);
        verify(Faillock.status(f, { deny: 3, unlockTime: 0, failInterval: 900 }, t0 + 99999999).lockedUntil > t0 + 99999999);
    }

    function test_formatWait() {
        compare(Faillock.formatWait(0), "0:00");
        compare(Faillock.formatWait(9), "0:09");
        compare(Faillock.formatWait(598), "9:58");
        compare(Faillock.formatWait(3725), "1:02:05");
    }

    function test_attemptsText() {
        compare(Faillock.attemptsText(1), "1 attempt left");
        compare(Faillock.attemptsText(3), "3 attempts left");
    }
}
