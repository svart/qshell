// Launcher state: open or not, the query, the tab, ranked results from
// every provider per tab, the usage history that ranks them and the chosen
// view, both saved in $XDG_STATE_HOME/qshell/launcher.json. Ranking:
// lib/launcher.js.
// Providers and their contract: docs/explanation/architecture.md.
//   qs -c qshell ipc call launcher toggle
//   qs -c qshell ipc call launcher search fire
//   qs -c qshell ipc call launcher view grid
//   qs -c qshell ipc call launcher tab actions
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "../lib/launcher.js" as LauncherLib

Singleton {
    id: root

    property bool open: false
    property string query: ""
    // Result view: "list" (rows) or "grid" (big icons); saved.
    property string view: "list"
    // Every source of items implements providerId, items and activate().
    readonly property var providers: [LauncherApps, LauncherCommands, LauncherFiles]
    // All combines application, action, and command results.
    readonly property var tabs: [
        {
            id: "all"
        },
        {
            id: "files",
            kinds: ["file", "folder"]
        },
        {
            id: "apps",
            kinds: ["app"]
        },
        {
            id: "actions",
            kinds: ["action"]
        },
        {
            id: "commands",
            kinds: ["command"]
        }
    ]
    // The shown tab; the first one each time the launcher opens.
    property string tab: tabs[0].id
    readonly property int minFileQueryLength: 3
    readonly property string fileQuery: {
        const text = query.trim();
        return open && tab === "files" && text.length >= minFileQueryLength ? text : "";
    }
    readonly property string fileStatus: LauncherFiles.statusText
    // Rank each tab independently so All keeps the fallback matches from its sources.
    readonly property var tabResults: {
        const sources = providers.map(p => ({
                    id: p.providerId,
                    items: p === LauncherFiles && (fileQuery === "" || p.query !== fileQuery) ? [] : p.items
                }));
        const now = Date.now();
        const out = {};
        const combined = [];
        for (const t of tabs.slice(1)) {
            out[t.id] = LauncherLib.rank(sources, query, usage, now, undefined, t.kinds);
            if (t.id !== "files")
                combined.push(...out[t.id]);
        }
        out.all = LauncherLib.sortResults(combined, query.trim() !== "");
        return out;
    }
    readonly property var results: tabResults[tab] ?? []

    // Usage key ("apps:firefox") → { s: decaying count, t: last use, ms }.
    property var usage: ({})
    property bool stateLoaded: false
    property bool stateDirReady: false
    readonly property string stateDir: (Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state") + "/qshell"
    // Entries kept in the file: the most used.
    readonly property int usageCap: 300

    function show() {
        query = "";
        tab = tabs[0].id;
        open = true;
    }

    function setTab(id) {
        if (tabs.some(t => t.id === id))
            tab = id;
    }

    // The next (+1) or previous (-1) tab; stops at the ends.
    function moveTab(step) {
        const i = tabs.findIndex(t => t.id === tab);
        tab = tabs[Math.max(0, Math.min(tabs.length - 1, i + step))].id;
    }

    function hide() {
        open = false;
    }

    function setView(v) {
        if (!LauncherLib.isView(v) || v === view)
            return;
        view = v;
        saveTimer.restart();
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

    Binding {
        target: LauncherFiles
        property: "query"
        value: root.fileQuery
    }

    Timer {
        id: saveTimer
        interval: 500
        onTriggered: {
            // Before the first read, a write would drop the saved state.
            if (root.stateLoaded && root.stateDirReady)
                stateFile.setText(LauncherLib.serializeState({
                    usage: root.usage,
                    view: root.view
                }, Date.now(), root.usageCap));
        }
    }

    Process {
        command: ["install", "-d", "-m", "700", root.stateDir]
        running: true
        onExited: code => {
            root.stateDirReady = code === 0;
            if (code !== 0)
                console.warn("launcher: cannot create", root.stateDir, "- usage and view are not saved");
        }
    }

    FileView {
        id: stateFile

        path: root.stateDir + "/launcher.json"
        atomicWrites: true
        printErrors: false
        onLoaded: {
            // Only the first read: later "loaded" signals follow our own writes.
            if (root.stateLoaded)
                return;
            const state = LauncherLib.parseState(text());
            root.usage = state.usage;
            root.view = state.view;
            root.stateLoaded = true;
        }
        onLoadFailed: root.stateLoaded = true
        onSaveFailed: error => console.warn("launcher: cannot save state:", FileViewError.toString(error))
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

        // "list" or "grid"; other values are ignored.
        function view(name: string): void {
            root.setView(name);
        }

        // "all", "apps", "actions", "commands" or "files".
        function tab(id: string): void {
            root.setTab(id);
        }

        // Opens All with this query; returns the first results available
        // immediately, one per line ("<kind>\t<title>\t<subtitle>").
        function search(text: string): string {
            root.show();
            root.query = text;
            return root.results.slice(0, 10).map(r => r.item.kind + "\t" + r.item.title + "\t" + r.item.subtitle).join("\n");
        }
    }
}
