// Screen backlight: percent from sysfs, changed with brightnessctl.
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    // waybar picks the "best" device; this laptop has only this one.
    readonly property string device: "intel_backlight"
    property int brightness: -1
    property int maxBrightness: -1
    // Both files read (they load in no fixed order at startup).
    readonly property bool ready: brightness >= 0 && maxBrightness > 0
    // waybar: round(actual * 100 / max)
    readonly property int percent: ready ? Math.round(brightness * 100 / maxBrightness) : 0
    // Keep the slider disabled until the initial lid read completes.
    property bool lidClosed: true

    // Absolute brightness from the control center slider (never 0). While a
    // brightnessctl runs, only the latest value waits: dragging does not
    // start a process per mouse move.
    property int pendingPercent: -1
    onLidClosedChanged: {
        if (lidClosed)
            pendingPercent = -1;
    }

    function setPercent(percent) {
        if (lidClosed)
            return;
        pendingPercent = Math.max(1, Math.min(100, Math.round(percent)));
        if (!setter.running)
            applyPending();
    }

    function applyPending() {
        if (pendingPercent < 0)
            return;
        const percent = pendingPercent;
        pendingPercent = -1;
        // Check again before writing, including when a drag queued a value
        // and the lid closed before the next poll.
        lidState.reload();
        if (!lidState.text().trim().endsWith("closed"))
            setter.exec(["brightnessctl", "-q", "-n", "-d", device, "set", percent + "%"]);
    }

    FileView {
        id: lidState
        path: "/proc/acpi/button/lid/LID/state"
        blockAllReads: true
        printErrors: false
        onLoaded: root.lidClosed = text().trim().endsWith("closed")
        onLoadFailed: root.lidClosed = false
    }

    Timer {
        interval: 1000
        running: true
        repeat: true
        onTriggered: lidState.reload()
    }

    FileView {
        id: current
        path: "/sys/class/backlight/" + root.device + "/brightness"
        onLoaded: root.brightness = parseInt(text())
    }

    FileView {
        path: "/sys/class/backlight/" + root.device + "/max_brightness"
        onLoaded: root.maxBrightness = parseInt(text())
    }

    Process {
        id: setter
        onExited: root.applyPending()
    }

    // The kernel sends a udev "change" event for every brightness write
    // (brightness keys via niri's brightnessctl, the control center's slider, logind).
    // waybar listens to the same events through libudev. One event, one read,
    // so quick key presses show every step.
    Process {
        id: monitor
        command: ["udevadm", "monitor", "--udev", "--subsystem-match=backlight"]
        running: true
        stdout: SplitParser {
            onRead: line => {
                if (line.includes(" change ") && line.includes("/" + root.device + " "))
                    current.reload();
            }
        }
        onExited: restartMonitor.start()
    }

    Timer {
        id: restartMonitor
        interval: 1000
        onTriggered: {
            current.reload();
            monitor.running = true;
        }
    }
}
