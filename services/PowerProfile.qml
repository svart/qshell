// Read the firmware power profile, falling back to TLP on older laptops.
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    property string profile: ""
    property bool usesTlp: false
    // Switching needs root: a small helper run through pkexec writes the
    // profile to sysfs (Battery uses it for the charge limit too); a polkit
    // rule lets wheel users run it without a password (contrib/polkit,
    // `sudo make install-power-helper`).
    readonly property string helper: "/usr/local/bin/qshell-power-profile"
    property bool helperInstalled: false

    function refreshProfile() {
        if (usesTlp)
            tlpMode.running = true;
        else
            file.reload();
    }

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
        onExited: root.refreshProfile()
    }

    FileView {
        id: file
        path: "/sys/firmware/acpi/platform_profile"
        printErrors: false
        onLoaded: root.profile = text().trim()
        onLoadFailed: {
            root.usesTlp = true;
            root.refreshProfile();
        }
    }

    Process {
        id: tlpMode
        command: ["tlp-stat", "-m"]
        stdout: StdioCollector {
            onStreamFinished: {
                const mode = text.trim().split("/")[0];
                root.profile = mode === "power-saver" ? "low-power" : mode;
            }
        }
    }

    Timer {
        interval: root.usesTlp ? 5000 : 1000
        running: true
        repeat: true
        onTriggered: root.refreshProfile()
    }

    IpcHandler {
        target: "powerprofile"

        function refresh(): void {
            root.refreshProfile();
        }
    }
}
