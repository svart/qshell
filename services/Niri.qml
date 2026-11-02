// niri IPC: one event-stream connection on $NIRI_SOCKET for the whole shell.
// State updates are in lib/niri.js: keyboard layouts, workspaces, windows.
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "../lib/niri.js" as NiriLib

Singleton {
    id: root

    property var state: NiriLib.initialState()
    // Full name of the active layout as niri reports it, e.g. "English (US)".
    readonly property string keyboardLayout: NiriLib.currentLayout(state)

    // Runs `niri msg action <args>` (actions go through a separate request,
    // not the event-stream socket).
    function action(args) {
        Quickshell.execDetached(["niri", "msg", "action"].concat(args));
    }

    function focusWindow(id) {
        action(["focus-window", "--id", String(id)]);
    }

    Socket {
        id: socket

        path: Quickshell.env("NIRI_SOCKET")
        connected: true

        onConnectedChanged: {
            if (connected) {
                write("\"EventStream\"\n");
                flush();
            } else {
                reconnect.start();
            }
        }

        parser: SplitParser {
            onRead: line => {
                try {
                    root.state = NiriLib.reduce(root.state, JSON.parse(line));
                } catch (e) {
                    console.warn("niri: cannot parse event:", e);
                }
            }
        }
    }

    // niri restarted or the socket dropped: try again.
    Timer {
        id: reconnect
        interval: 1000
        onTriggered: socket.connected = true
    }
}
