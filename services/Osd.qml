// On-screen display state: what to show and whether it is showing.
// Shown only on request, from the keyboard: niri's volume, brightness and
// mic-mute binds run pactl/brightnessctl (so the keys work without the
// shell) and then `qs -c qshell ipc call osd volume|brightness|mic`
// (one function per kind: "show" would clash with `qs ipc show`).
// Changes from the control center, pavucontrol or apps show nothing.
// modules/Osd.qml draws it; notification popups move down while it shows.
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs

Singleton {
    id: root

    // "volume", "brightness" or "mic"
    property string kind: "volume"
    property bool shown: false

    function show(newKind) {
        if (newKind !== "volume" && newKind !== "brightness" && newKind !== "mic")
            return;
        kind = newKind;
        shown = true;
        hideTimer.restart();
    }

    Timer {
        id: hideTimer
        interval: Theme.osdDuration
        onTriggered: root.shown = false
    }

    IpcHandler {
        target: "osd"

        function volume(): void {
            root.show("volume");
        }

        function brightness(): void {
            root.show("brightness");
        }

        function mic(): void {
            root.show("mic");
        }
    }
}
