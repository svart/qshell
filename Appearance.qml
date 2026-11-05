// Light or dark look (notifications, center, OSD, polkit dialog). Dark by
// default; "auto" follows the system color scheme
// (org.gnome.desktop.interface color-scheme, as GTK/libadwaita apps do).
// The control center tile and
// `qs -c qshell ipc call appearance setMode dark|light|auto` change it; the
// mode is saved in $XDG_STATE_HOME/qshell/appearance.json.
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "lib/appearance.js" as AppearanceLib

Singleton {
    id: root

    property string mode: "dark"
    property bool systemDark: false
    readonly property bool dark: mode === "dark" || (mode === "auto" && systemDark)
    readonly property string stateDir: (Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state") + "/qshell"

    // Sets and saves the mode; other values are ignored.
    function setMode(newMode) {
        if (!AppearanceLib.isMode(newMode))
            return;
        mode = newMode;
        state.setText(AppearanceLib.serializeState(newMode));
    }

    function toggle() {
        setMode(dark ? "light" : "dark");
    }

    // The state folder may not exist yet; it is created long before the
    // first save, which needs a click or an IPC call.
    Process {
        command: ["install", "-d", "-m", "700", root.stateDir]
        running: true
        onExited: code => {
            if (code !== 0)
                console.warn("appearance: cannot create", root.stateDir, "- the mode is not saved");
        }
    }

    FileView {
        id: state
        path: root.stateDir + "/appearance.json"
        atomicWrites: true
        printErrors: false
        // Missing or unknown file: keep the default.
        onLoaded: root.mode = AppearanceLib.parseState(text()) || root.mode
        onSaveFailed: error => console.warn("appearance: cannot save the mode:", FileViewError.toString(error))
    }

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
            root.setMode(mode);
        }

        function toggle(): void {
            root.toggle();
        }
    }
}
