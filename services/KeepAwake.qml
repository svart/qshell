// Keep awake: while on, every bar holds a Wayland idle inhibitor
// (Bar.qml). The swayidle timeouts also check this service over IPC so
// they stay inhibited when the lock screen hides the bar. A logind "handle-lid-switch" block
// inhibitor stops the lid from suspending too; a "sleep" blocker would
// not (LidSwitchIgnoreInhibited defaults to yes). Its command exits when
// this shell process dies, so a crash cannot leave the lid blocked.
//   qs -c qshell ipc call keepawake toggle
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs

Singleton {
    id: root

    property bool externalMonitor: false
    property var manualOverride: null
    readonly property bool automatic: Features.idle && Battery.ready && !Battery.onBattery && externalMonitor
    readonly property bool on: manualOverride === null ? automatic : manualOverride

    onAutomaticChanged: manualOverride = null

    function toggle(): bool {
        const next = !on;
        manualOverride = next === automatic ? null : next;
        return next;
    }

    Process {
        id: connectorProbe
        // Connector status survives display blanking. DP also covers USB-C DP Alt Mode.
        command: ["sh", "-c", `
            for status in /sys/class/drm/card*-DP-*/status /sys/class/drm/card*-HDMI-*/status \
                          /sys/class/drm/card*-DVI-*/status /sys/class/drm/card*-VGA-*/status \
                          /sys/class/drm/card*-USB-*/status; do
                if [ -r "$status" ] && read -r state < "$status" && [ "$state" = connected ]; then
                    exit 0
                fi
            done
            exit 1
        `]
        onExited: code => root.externalMonitor = code === 0
    }

    Process {
        id: connectorMonitor
        command: ["udevadm", "monitor", "--udev", "--subsystem-match=drm"]
        running: Features.idle
        onStarted: rescan.restart()
        onExited: {
            root.externalMonitor = false;
            if (Features.idle)
                restartMonitor.start();
        }
        stdout: SplitParser {
            onRead: line => {
                if (line.trim().endsWith("(drm)"))
                    rescan.restart();
            }
        }
    }

    Timer {
        id: rescan
        interval: 100
        onTriggered: {
            if (connectorProbe.running)
                restart();
            else
                connectorProbe.running = true;
        }
    }

    Timer {
        id: restartMonitor
        interval: 1000
        onTriggered: connectorMonitor.running = true
    }

    Process {
        command: ["systemd-inhibit", "--what=handle-lid-switch", "--mode=block", "--who=qshell", "--why=Keep Awake is on", "tail", "--pid=" + Quickshell.processId, "-f", "/dev/null"]
        running: root.on
    }

    IpcHandler {
        target: "keepawake"

        function toggle(): bool {
            return root.toggle();
        }

        function get(): bool {
            return root.on;
        }
    }
}
