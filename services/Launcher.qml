// Launcher state: open or not, the query, ranked results from every
// provider, and the usage history that ranks them
// ($XDG_STATE_HOME/qshell/launcher.json). Ranking: lib/launcher.js.
// Providers and their contract: tasks/plan.md#provider-contract.
//   qs -c qshell ipc call launcher toggle
//   qs -c qshell ipc call launcher search fire
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "../lib/launcher.js" as LauncherLib

Singleton {
    id: root

    property bool open: false
    property string query: ""
    // Every source of items. A new one: a service with providerId, items,
    // activate() and optionally search(query).
    readonly property var providers: [LauncherApps]
    readonly property var results: LauncherLib.rank(providers.map(p => ({
                id: p.providerId,
                items: p.items
            })), query, usage, Date.now())

    // Usage key ("apps:firefox") → { s: decaying count, t: last use, ms }.
    property var usage: ({})
    property bool usageLoaded: false
    property bool stateDirReady: false
    readonly property string stateDir: (Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state") + "/qshell"
    // Entries kept in the file: the most used.
    readonly property int usageCap: 300

    function show() {
        query = "";
        open = true;
    }

    function hide() {
        open = false;
    }

    function toggle() {
        if (open)
            hide();
        else
            show();
    }

    // Records the use, closes, then runs the item through its provider.
    function activate(result) {
        const provider = providers.find(p => p.providerId === result?.provider);
        if (!provider)
            return;
        usage = LauncherLib.recordUse(usage, result.usageKey, Date.now());
        saveTimer.restart();
        hide();
        provider.activate(result.item);
    }

    onQueryChanged: {
        for (const p of providers) {
            if (typeof p.search === "function")
                p.search(query);
        }
    }

    Timer {
        id: saveTimer
        interval: 500
        onTriggered: {
            // Before the first read, a write would drop the saved history.
            if (root.usageLoaded && root.stateDirReady)
                usageFile.setText(LauncherLib.serializeUsage(root.usage, Date.now(), root.usageCap));
        }
    }

    Process {
        command: ["install", "-d", "-m", "700", root.stateDir]
        running: true
        onExited: code => {
            root.stateDirReady = code === 0;
            if (code !== 0)
                console.warn("launcher: cannot create", root.stateDir, "- usage is not saved");
        }
    }

    FileView {
        id: usageFile

        path: root.stateDir + "/launcher.json"
        atomicWrites: true
        printErrors: false
        onLoaded: {
            // Only the first read: later "loaded" signals follow our own writes.
            if (root.usageLoaded)
                return;
            root.usage = LauncherLib.parseUsage(text());
            root.usageLoaded = true;
        }
        onLoadFailed: root.usageLoaded = true
        onSaveFailed: error => console.warn("launcher: cannot save usage:", FileViewError.toString(error))
    }

    IpcHandler {
        target: "launcher"

        function toggle(): void {
            root.toggle();
        }

        function open(): void {
            root.show();
        }

        function close(): void {
            root.hide();
        }

        // Opens with this query; returns the first results, one per line
        // ("<kind>\t<title>\t<subtitle>"), for scripts and checks.
        function search(text: string): string {
            root.show();
            root.query = text;
            return root.results.slice(0, 10).map(r => r.item.kind + "\t" + r.item.title + "\t" + r.item.subtitle).join("\n");
        }
    }
}
