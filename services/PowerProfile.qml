// ACPI platform profile (TLP sets it; no power-profiles-daemon here).
// sysfs has no change notification: poll every 10 s like waybar did, and
// `qs -c qshell ipc call powerprofile refresh` updates at once (power.fish).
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
        interval: 10000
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
