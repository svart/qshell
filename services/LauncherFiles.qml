pragma Singleton
pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    readonly property string providerId: "files"
    property string query: ""
    property var items: []
    property string statusText: ""

    function activate(item) {
        Niri.action(["spawn", "--", "xdg-open", item.path]);
    }

    onQueryChanged: {
        debounce.stop();
        lookup.active = false;
        root.items = [];
        root.statusText = root.query === "" ? "" : "Searching files…";
        if (root.query !== "")
            debounce.start();
    }

    Timer {
        id: debounce
        interval: 150
        onTriggered: lookup.active = true
    }

    // Destroy the process when the query changes so an old reply cannot
    // repopulate a cleared tab or replace the current results.
    Loader {
        id: lookup
        active: false

        sourceComponent: Process {
            command: ["timeout", "3s", "python3", Quickshell.shellDir + "/scripts/launcher-files.py", root.query]
            running: true
            stdout: StdioCollector {
                id: output
            }
            onExited: code => {
                if (code === 0) {
                    root.items = JSON.parse(output.text);
                    root.statusText = "";
                } else {
                    root.statusText = "File search unavailable";
                }
            }
        }
    }
}
