// Light or dark look. "auto" follows the system color scheme
// (org.gnome.desktop.interface color-scheme, as GTK/libadwaita apps do);
// `qs -c qshell ipc call appearance setMode dark|light|auto` overrides it
// until the shell restarts.
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "lib/appearance.js" as AppearanceLib

Singleton {
    id: root

    property string mode: "auto"
    property bool systemDark: false
    readonly property bool dark: mode === "dark" || (mode === "auto" && systemDark)

    Process {
        command: ["gsettings", "get", "org.gnome.desktop.interface", "color-scheme"]
        running: true
        stdout: StdioCollector {
            onStreamFinished: root.systemDark = AppearanceLib.isDark(text)
        }
    }

    Process {
        id: monitor
        command: ["gsettings", "monitor", "org.gnome.desktop.interface", "color-scheme"]
        running: true
        stdout: SplitParser {
            onRead: line => root.systemDark = AppearanceLib.isDark(line)
        }
        onExited: restartMonitor.start()
    }

    Timer {
        id: restartMonitor
        interval: 5000
        onTriggered: monitor.running = true
    }

    IpcHandler {
        target: "appearance"

        function setMode(mode: string): void {
            if (mode === "auto" || mode === "dark" || mode === "light")
                root.mode = mode;
        }

        function toggle(): void {
            root.mode = root.dark ? "light" : "dark";
        }
    }
}
