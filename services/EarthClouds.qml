pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "../lib/wallpaper.js" as WallpaperLib

Singleton {
    id: root

    readonly property bool active: Solar.active && Solar.settings.clouds
    readonly property string cachePath: Wallpaper.cacheHome + "/qshell/earth-clouds.png"
    property real cachedAt: 0
    property bool failed: false
    readonly property int ageMinutes: Math.max(0, Math.floor((Time.now.getTime() - cachedAt) / 60000))
    readonly property bool fresh: active && cachedAt > 0 && ageMinutes < 12 * 60
    readonly property string source: fresh ? WallpaperLib.fileUri(cachePath) + "?v=" + cachedAt : ""
    readonly property string attribution: "Contains modified EUMETSAT data"
    readonly property string ageText: ageMinutes < 1 ? "Cached just now"
        : ageMinutes < 60 ? "Cached " + ageMinutes + " min ago"
        : "Cached " + Math.floor(ageMinutes / 60) + " h ago"
    readonly property string status: fresh ? ageText + (failed ? " · Update unavailable" : "")
        : cachedAt > 0 ? "Cached cloud image expired"
        : failed ? "Cloud image unavailable" : "Loading cloud image…"

    onActiveChanged: {
        if (active) {
            fetch.running = true;
        } else {
            refresh.stop();
            fetch.running = false;
            cachedAt = 0;
            failed = false;
        }
    }

    Timer {
        id: refresh
        interval: (root.failed ? 5 : 60) * 60000
        onTriggered: fetch.running = root.active
    }

    Process {
        id: fetch
        command: ["timeout", "30s", "python3", Quickshell.shellPath("scripts/earth-clouds.py"), root.cachePath]

        stdout: SplitParser {
            onRead: line => {
                const timestamp = Number(line);
                if (root.active && Number.isFinite(timestamp) && timestamp > 0)
                    root.cachedAt = timestamp;
            }
        }

        onStarted: {
            if (!root.active)
                running = false;
        }

        onExited: code => {
            if (root.active) {
                root.failed = code !== 0;
                refresh.restart();
            }
        }
    }
}
