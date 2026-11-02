// ACPI platform profile (TLP sets it; no power-profiles-daemon here).
// The file has no change notification QML can watch (no inotify, no udev
// event), so it is read every second: any change, including TLP's own on
// AC plug, shows within a second. `qs -c qshell ipc call powerprofile
// refresh` updates at once.
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    property string profile: ""
    // Switching needs root: a small helper run through pkexec writes the
    // profile to sysfs (Battery uses it for the charge limit too); a polkit
    // rule lets wheel users run it without a password (contrib/polkit,
    // `sudo make install-power-helper`).
    readonly property string helper: "/usr/local/bin/qshell-power-profile"
    property bool helperInstalled: false

    // name: "low-power", "balanced" or "performance" (sysfs names).
    function setProfile(name) {
        if (helperInstalled && ["low-power", "balanced", "performance"].includes(name))
            switcher.exec(["pkexec", helper, name]);
    }

    Process {
        command: ["test", "-x", root.helper]
        running: true
        onExited: code => root.helperInstalled = code === 0
    }

    Process {
        id: switcher
        onExited: file.reload()
    }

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
