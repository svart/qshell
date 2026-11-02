// CPU usage from /proc/stat deltas every 10 s (waybar cpu defaults).
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "../lib/proc.js" as Proc

Singleton {
    id: root

    // [total, core0, core1, ...] in whole percent.
    property var usage: [0]
    property var previous: null

    FileView {
        id: stat
        path: "/proc/stat"
        onLoaded: {
            const current = Proc.parseStat(text());
            root.usage = Proc.cpuUsage(root.previous, current);
            root.previous = current;
        }
    }

    Timer {
        interval: 10000
        running: true
        repeat: true
        onTriggered: stat.reload()
    }
}
