// RAM use from /proc/meminfo every 30 s (waybar memory defaults).
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "../lib/proc.js" as Proc

Singleton {
    id: root

    // { percent, usedGiB, totalGiB }
    property var stats: ({
            percent: 0,
            usedGiB: 0,
            totalGiB: 0
        })

    FileView {
        id: meminfo
        path: "/proc/meminfo"
        onLoaded: root.stats = Proc.memory(Proc.parseMeminfo(text()))
    }

    Timer {
        interval: 30000
        running: true
        repeat: true
        onTriggered: meminfo.reload()
    }
}
