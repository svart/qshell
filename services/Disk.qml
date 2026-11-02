// Disk use of /home every 60 s (waybar disk config). QML has no statvfs,
// so `df` reports the same numbers: size = blocks, used = blocks - free.
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    readonly property string path: "/home"
    // waybar "states" from the disk config.
    readonly property var states: ({
            warning: 80,
            critical: 90
        })
    property real size: 0
    property real used: 0
    // waybar: (blocks - free) * 100 / blocks, truncated.
    readonly property int percentUsed: size > 0 ? Math.trunc(used * 100 / size) : 0

    Process {
        id: df
        command: ["df", "-B1", "--output=size,used", root.path]
        running: true
        stdout: StdioCollector {
            onStreamFinished: {
                const f = text.trim().split("\n").pop().trim().split(/\s+/).map(Number);
                if (f.length === 2 && f.every(Number.isFinite)) {
                    root.size = f[0];
                    root.used = f[1];
                }
            }
        }
    }

    Timer {
        interval: 60000
        running: true
        repeat: true
        onTriggered: df.running = true
    }
}
