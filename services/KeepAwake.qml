// Keep awake: while on, every bar holds a Wayland idle inhibitor
// (Bar.qml), so niri sends no idle events and swayidle neither locks,
// turns the screen off nor suspends. A logind "handle-lid-switch" block
// inhibitor stops the lid from suspending too; a "sleep" blocker would
// not (LidSwitchIgnoreInhibited defaults to yes). Its command exits when
// this shell process dies, so a crash cannot leave the lid blocked. Not
// saved: off after a restart, so it cannot stay on by mistake.
//   qs -c qshell ipc call keepawake toggle
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    property bool on: false

    Process {
        command: ["systemd-inhibit", "--what=handle-lid-switch", "--mode=block", "--who=qshell", "--why=Keep Awake is on", "tail", "--pid=" + Quickshell.processId, "-f", "/dev/null"]
        running: root.on
    }

    IpcHandler {
        target: "keepawake"

        function toggle(): bool {
            root.on = !root.on;
            return root.on;
        }

        function get(): bool {
            return root.on;
        }
    }
}
