// Disk use of / and /home every 60 s. QML has no statvfs, so `df` reports
// the same numbers: size = blocks, used = blocks - free.
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs
import "../lib/disk.js" as DiskLib

Singleton {
    id: root

    // Percent used at or above which a mount is "warning" or "critical"
    // (settings window, Thresholds page).
    readonly property var states: Config.values.thresholds.disk
    // [{ mount, size, used, percent }] for / and /home.
    property var mounts: []
    readonly property var fullest: DiskLib.fullest(mounts)

    Process {
        id: df
        command: ["df", "-B1", "--output=target,size,used", "/", "/home"]
        running: true
        stdout: StdioCollector {
            onStreamFinished: root.mounts = DiskLib.parseDf(text)
        }
    }

    Timer {
        interval: 60000
        running: true
        repeat: true
        onTriggered: df.running = true
    }
}
