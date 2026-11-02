// ACPI platform profile (TLP sets it; no power-profiles-daemon here).
// The file has no change notification QML can watch (no inotify, no udev
// event), so it is read every second: any change, including TLP's own on
// AC plug, shows within a second. `qs -c qshell ipc call powerprofile
// refresh` updates at once (power.fish, after a switch).
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    property string profile: ""

    FileView {
        id: file
        path: "/sys/firmware/acpi/platform_profile"
        onLoaded: root.profile = text().trim()
    }

    Timer {
        interval: 1000
        running: true
        repeat: true
        onTriggered: file.reload()
    }

    IpcHandler {
        target: "powerprofile"

        function refresh(): void {
            file.reload();
        }
    }
}
