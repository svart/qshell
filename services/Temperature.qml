// CPU temperature from thermal_zone0 every 10 s (waybar temperature defaults).
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "../lib/proc.js" as Proc

Singleton {
    id: root

    // waybar "critical-threshold"
    readonly property int criticalThreshold: 75
    property int celsius: 0
    readonly property bool critical: celsius >= criticalThreshold

    FileView {
        id: zone
        path: "/sys/class/thermal/thermal_zone0/temp"
        onLoaded: root.celsius = Proc.temperature(text())
    }

    Timer {
        interval: 10000
        running: true
        repeat: true
        onTriggered: zone.reload()
    }
}
