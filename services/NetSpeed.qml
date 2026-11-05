// Download and upload rate of the default-route interface (Network.iface)
// from /proc/net/dev deltas every 2 s, with a 2-minute history for the
// system panel's graph.
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "../lib/net.js" as NetLib
import "../lib/graph.js" as Graph

Singleton {
    id: root

    // Bytes per second.
    property real down: 0
    property real up: 0
    // Last 60 samples (2 minutes) of each.
    property var downHistory: []
    property var upHistory: []
    // Shared top of the graph scale, at least 100 kB/s.
    readonly property real graphMax: Graph.scaleMax([downHistory, upHistory], 100000)

    property var previous: null

    FileView {
        id: dev
        path: "/proc/net/dev"
        onLoaded: {
            const iface = Network.iface;
            const bytes = NetLib.netDevBytes(text(), iface);
            const current = bytes ? Object.assign({ iface: iface, time: Date.now() }, bytes) : null;
            const r = NetLib.rate(root.previous, current);
            root.previous = current;
            root.down = r.rx;
            root.up = r.tx;
            root.downHistory = Graph.push(root.downHistory, r.rx, 60);
            root.upHistory = Graph.push(root.upHistory, r.tx, 60);
        }
    }

    Timer {
        interval: 2000
        running: true
        repeat: true
        onTriggered: dev.reload()
    }
}
