// CPU usage from /proc/stat deltas every 2 s, with a 2-minute history for
// the system panel's graph.
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "../lib/proc.js" as Proc
import "../lib/graph.js" as Graph

Singleton {
    id: root

    // [total, core0, core1, ...] in whole percent.
    property var usage: [0]
    property var previous: null
    // Total usage, last 60 samples (2 minutes).
    property var history: []

    FileView {
        id: stat
        path: "/proc/stat"
        onLoaded: {
            const current = Proc.parseStat(text());
            root.usage = Proc.cpuUsage(root.previous, current);
            root.previous = current;
            root.history = Graph.push(root.history, root.usage[0], 60);
        }
    }

    Timer {
        interval: 2000
        running: true
        repeat: true
        onTriggered: stat.reload()
    }
}
