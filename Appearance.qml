// Light or dark look, kept in the system setting other apps follow:
// org.gnome.desktop.interface color-scheme ('prefer-dark' = dark, anything
// else = light, as GNOME's Appearance panel writes it). The portal passes
// it on as org.freedesktop.appearance color-scheme: Firefox, GTK4 and
// libadwaita apps, and Qt apps with the xdgdesktopportal theme follow it.
// The control center tile and
// `qs -c qshell ipc call appearance setMode dark|light` write it; a change
// from elsewhere (gsettings, a dark-mode scheduler) shows here too.
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "lib/appearance.js" as AppearanceLib

Singleton {
    id: root

    // Dark until gsettings answers (a few ms after start).
    property bool dark: true

    // Writes the system setting; `dark` follows when gsettings reports the
    // change, so the shell never shows a mode the system does not have.
    // Other values are ignored.
    function setMode(mode) {
        if (AppearanceLib.isMode(mode))
            Quickshell.execDetached(["gsettings", "set", "org.gnome.desktop.interface", "color-scheme", AppearanceLib.colorScheme(mode)]);
    }

    function toggle() {
        setMode(dark ? "light" : "dark");
    }

    Process {
        command: ["gsettings", "get", "org.gnome.desktop.interface", "color-scheme"]
        running: true
        stdout: StdioCollector {
            onStreamFinished: root.dark = AppearanceLib.isDark(text)
        }
    }

    Process {
        id: monitor
        command: ["gsettings", "monitor", "org.gnome.desktop.interface", "color-scheme"]
        running: true
        stdout: SplitParser {
            onRead: line => root.dark = AppearanceLib.isDark(line)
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
