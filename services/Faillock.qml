// pam_faillock state for the lock screen (lib/faillock.js): attempts left
// and the end of a lock-out. Read at start and after each wrong password.
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "../lib/faillock.js" as FaillockLib

Singleton {
    id: root

    property var conf: FaillockLib.parseConf("")
    property var failures: []
    property real now: Date.now()
    readonly property var status: FaillockLib.status(failures, conf, now)
    readonly property int deny: conf.deny
    readonly property int attemptsLeft: status.left
    readonly property bool lockedOut: status.lockedUntil > now
    // unlock_time = never: only `faillock --reset` (as root) ends it.
    readonly property bool lockedForever: lockedOut && status.lockedUntil === Number.MAX_SAFE_INTEGER
    readonly property int secondsLeft: lockedOut && !lockedForever ? Math.ceil((status.lockedUntil - now) / 1000) : 0

    function refresh() {
        now = Date.now();
        tally.running = true;
    }

    FileView {
        path: "/etc/security/faillock.conf"
        printErrors: false
        onLoaded: root.conf = FaillockLib.parseConf(text())
    }

    // The tally file belongs to the user: no root needed.
    Process {
        id: tally
        command: ["faillock", "--user", Quickshell.env("USER")]
        running: true
        stdout: StdioCollector {
            onStreamFinished: {
                root.failures = FaillockLib.parseTally(text);
                root.now = Date.now();
            }
        }
    }

    // The countdown; at its end the tally is read again.
    Timer {
        interval: 1000
        running: root.lockedOut && !root.lockedForever
        repeat: true
        onTriggered: {
            root.now = Date.now();
            if (!root.lockedOut)
                root.refresh();
        }
    }
}
