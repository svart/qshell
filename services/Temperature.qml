// Temperature from thermal_zone0 every 2 s, with a 2-minute history for the
// system panel's graph.
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "../lib/proc.js" as Proc
import "../lib/graph.js" as Graph

Singleton {
    id: root

    // waybar "critical-threshold"
    readonly property int criticalThreshold: 75
    property int celsius: 0
    // Last 60 samples (2 minutes).
    property var history: []
    readonly property bool critical: celsius >= criticalThreshold

    FileView {
        id: zone
        path: "/sys/class/thermal/thermal_zone0/temp"
        onLoaded: {
            root.celsius = Proc.temperature(text());
            root.history = Graph.push(root.history, root.celsius, 60);
        }
    }

    Timer {
        interval: 2000
        running: true
        repeat: true
        onTriggered: zone.reload()
    }
}
