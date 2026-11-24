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
    signal eventReceived(var event)
    // Full name of the active layout as niri reports it, e.g. "English (US)".
    readonly property string keyboardLayout: NiriLib.currentLayout(state)
    // Output of the focused workspace ("eDP-1"), and its screen; the first
    // screen when unknown.
    readonly property string focusedOutput: NiriLib.focusedOutput(state)
    readonly property ShellScreen focusedScreen: {
        const screens = Quickshell.screens;
        for (let i = 0; i < screens.length; i++) {
            if (screens[i].name === focusedOutput)
                return screens[i];
        }
        return screens.length > 0 ? screens[0] : null;
    }

    // Runs `niri msg action <args>` (actions go through a separate request,
    // not the event-stream socket).
    function action(args) {
        Quickshell.execDetached(["niri", "msg", "action"].concat(args));
    }

    function focusWindow(id) {
        action(["focus-window", "--id", String(id)]);
    }

    // An action on a window. Actions that take --id get it; column actions
    // (maximize, center, tabbed, move to workspace) work on the focused
    // window, so it is focused first.
    function windowAction(id, name, takesId) {
        if (takesId)
            action([name, "--id", String(id)]);
        else
            Quickshell.execDetached(["sh", "-c", 'niri msg action focus-window --id "$1" && niri msg action "$2"', "sh", String(id), name]);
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
                    const event = JSON.parse(line);
                    root.state = NiriLib.reduce(root.state, event);
                    root.eventReceived(event);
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
