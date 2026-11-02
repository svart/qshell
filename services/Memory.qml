// RAM use from /proc/meminfo every 2 s, with a 2-minute history for the
// system panel's graph.
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "../lib/proc.js" as Proc
import "../lib/graph.js" as Graph

Singleton {
    id: root

    // { percent, usedGiB, totalGiB }
    property var stats: ({
            percent: 0,
            usedGiB: 0,
            totalGiB: 0
        })
    // Percent used, last 60 samples (2 minutes).
    property var history: []

    FileView {
        id: meminfo
        path: "/proc/meminfo"
        onLoaded: {
            root.stats = Proc.memory(Proc.parseMeminfo(text()));
            root.history = Graph.push(root.history, root.stats.percent, 60);
        }
    }

    Timer {
        interval: 2000
        running: true
        repeat: true
        onTriggered: meminfo.reload()
    }
}
