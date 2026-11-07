// CPU package temperature every 2 s, with a 2-minute history for the
// system panel's graph. The zone is found by type at start: zone numbers
// change between kernels, and thermal_zone0 (acpitz on ThinkPads) is
// smoothed by the firmware and lags the CPU.
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs
import "../lib/format.js" as Format
import "../lib/proc.js" as Proc
import "../lib/graph.js" as Graph

Singleton {
    id: root

    readonly property string zoneType: "x86_pkg_temp"
    readonly property string fallbackPath: "/sys/class/thermal/thermal_zone0/temp"
    // { warning, critical } in °C (settings window, Thresholds page).
    readonly property var states: Config.values.thresholds.temperature
    // "" until the zone is found.
    property string zonePath: ""
    property int celsius: 0
    // Last 60 samples (2 minutes).
    property var history: []
    // "", "warning" or "critical".
    readonly property string level: Format.stateAtLeast(celsius, states)

    Process {
        command: ["sh", "-c", "grep -H . /sys/class/thermal/thermal_zone*/type"]
        running: true
        stdout: StdioCollector {
            onStreamFinished: {
                const path = Proc.thermalZonePath(text, root.zoneType);
                if (path === "")
                    console.warn("temperature: no", root.zoneType, "zone, using", root.fallbackPath);
                root.zonePath = path || root.fallbackPath;
            }
        }
    }

    FileView {
        id: zone
        path: root.zonePath
        onLoaded: {
            root.celsius = Proc.temperature(text());
            root.history = Graph.push(root.history, root.celsius, 60);
        }
    }

    Timer {
        interval: 2000
        running: root.zonePath !== ""
        repeat: true
        onTriggered: zone.reload()
    }
}
