// Read and write speed of the whole physical disks from /proc/diskstats
// deltas every 2 s, with a 2-minute history for the system panel's graph.
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "../lib/disk.js" as DiskLib
import "../lib/graph.js" as Graph

Singleton {
    id: root

    // "nvme0n1", space-separated when there are more.
    property string devices: ""
    // Bytes per second.
    property real read: 0
    property real written: 0
    // Last 60 samples (2 minutes) of each.
    property var readHistory: []
    property var writtenHistory: []

    property var previous: null

    FileView {
        id: diskstats
        path: "/proc/diskstats"
        onLoaded: {
            const current = Object.assign({ time: Date.now() }, DiskLib.diskstatsBytes(text()));
            const r = DiskLib.rate(root.previous, current);
            root.previous = current;
            root.devices = current.devices;
            root.read = r.read;
            root.written = r.written;
            root.readHistory = Graph.push(root.readHistory, r.read, 60);
            root.writtenHistory = Graph.push(root.writtenHistory, r.written, 60);
        }
    }

    Timer {
        interval: 2000
        running: true
        repeat: true
        onTriggered: diskstats.reload()
    }
}
