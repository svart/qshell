// Launcher provider: applications from desktop entries, with their actions
// (lib/apps.js). Apps start through niri (`spawn`), so each gets its own
// systemd scope and outlives a restart of qshell. Provider contract:
// docs/explanation/architecture.md.
pragma Singleton
import QtQuick
import Quickshell
import "../lib/apps.js" as AppsLib

Singleton {
    id: root

    readonly property string providerId: "apps"
    property var items: []
    // For Terminal=true entries (one terminal on this system).
    readonly property var terminal: ["alacritty", "-e"]

    function activate(item) {
        const argv = AppsLib.launchArgv(item.command, item.terminal, item.directory, terminal);
        if (argv.length > 0)
            Niri.action(["spawn", "--"].concat(argv));
    }

    Component.onCompleted: rebuild.restart()

    // `values` changes once per entry while Quickshell scans (66 signals at
    // start here): build the items once the changes stop.
    Connections {
        target: DesktopEntries.applications

        function onValuesChanged() {
            rebuild.restart();
        }
    }

    Timer {
        id: rebuild
        interval: 100
        onTriggered: {
            root.items = AppsLib.entryItems(DesktopEntries.applications.values);
            // New or removed apps bring new icons.
            IconFiles.rescan();
        }
    }
}
