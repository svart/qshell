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

    // Absolute brightness from the control center slider (never 0). While a
    // brightnessctl runs, only the latest value waits: dragging does not
    // start a process per mouse move.
    property int pendingPercent: -1

    function setPercent(percent) {
        pendingPercent = Math.max(1, Math.min(100, Math.round(percent)));
        if (!setter.running)
            applyPending();
    }

    function applyPending() {
        if (pendingPercent < 0)
            return;
        setter.exec(["brightnessctl", "-q", "-n", "-d", device, "set", pendingPercent + "%"]);
        pendingPercent = -1;
    }

    // Scroll steps in waybar's sign (up = -1), 1% each. -n keeps it at 1 or
    // more (waybar allows 0, which turns many panels off).
    function scroll(steps) {
        if (steps === 0)
            return;
        setter.exec(["brightnessctl", "-q", "-n", "-d", device, "set", Math.abs(steps) + "%" + (steps < 0 ? "+" : "-")]);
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
    // (brightness keys via niri's brightnessctl, scrolling here, logind).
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
