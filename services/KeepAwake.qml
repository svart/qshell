// Keep awake: while on, every bar holds a Wayland idle inhibitor
// (Bar.qml), so niri sends no idle events and swayidle neither locks,
// turns the screen off nor suspends. Not saved: off after a restart, so
// it cannot stay on by mistake.
//   qs -c qshell ipc call keepawake toggle
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    property bool on: false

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
