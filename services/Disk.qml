// Disk use of / and /home every 60 s. QML has no statvfs, so `df` reports
// the same numbers: size = blocks, used = blocks - free.
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "../lib/disk.js" as DiskLib

Singleton {
    id: root

    // waybar "states" from the disk config.
    readonly property var states: ({
            warning: 80,
            critical: 90
        })
    // [{ mount, size, used, percent }] for / and /home.
    property var mounts: []
    readonly property var fullest: DiskLib.fullest(mounts)
    // /home, as the old bar module shows it.
    readonly property var home: mounts.find(m => m.mount === "/home") ?? null
    readonly property real size: home ? home.size : 0
    readonly property real used: home ? home.used : 0
    readonly property int percentUsed: home ? home.percent : 0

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
