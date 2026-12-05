// Filesystem use for configured paths every 60 s. QML has no statvfs, so `df` reports
// the same numbers: size = blocks, used = blocks - free.
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs
import "../lib/disk.js" as DiskLib

Singleton {
    id: root

    // Percent used at or above which a mount is "warning" or "critical"
    // (settings window, Thresholds page).
    readonly property var states: Config.values.thresholds.disk
    readonly property var paths: Config.values.systemMonitor.diskPaths
    readonly property string barPath: DiskLib.barPath(paths, Config.values.systemMonitor.barDiskPath)
    readonly property string pathsKey: JSON.stringify(paths)
    property var samples: []
    readonly property var mounts: samples.filter(sample => paths.includes(sample.mount))
    readonly property var barSample: mounts.find(sample => sample.mount === barPath)

    function refresh() {
        if (df.running || paths.length === 0)
            return;
        df.sampledPathsKey = pathsKey;
        df.exec(["df", "-B1", "--output=size,used,file", "--"].concat(paths));
    }

    onPathsKeyChanged: {
        samples = [];
        Qt.callLater(refresh);
    }
    Component.onCompleted: refresh()

    Process {
        id: df

        property string sampledPathsKey: ""
        stdout: StdioCollector {
            id: output
        }
        onExited: {
            if (sampledPathsKey === root.pathsKey)
                root.samples = DiskLib.parseDf(output.text);
            else
                root.refresh();
        }
    }

    Timer {
        interval: 60000
        running: true
        repeat: true
        onTriggered: root.refresh()
    }
}
