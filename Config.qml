// User settings from $XDG_CONFIG_HOME/qshell/config.json (or the path in
// QSHELL_CONFIG). Defaults and checks: lib/config.js. Read
// `Config.values.idle.ac.lockMinutes`; change with
// `Config.set("idle.ac.lockMinutes", 5)`. Hand edits apply at once.
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "lib/config.js" as ConfigLib

Singleton {
    id: root

    readonly property string path: Quickshell.env("QSHELL_CONFIG") || (Quickshell.env("XDG_CONFIG_HOME") || Quickshell.env("HOME") + "/.config") + "/qshell/config.json"
    readonly property string dir: path.substring(0, path.lastIndexOf("/"))
    // The file's object as read or last set; {} without a file.
    property var raw: ({})
    // The first read has completed, including the case with no config file.
    property bool ready: false
    readonly property var values: ConfigLib.merge(raw).values

    function set(key, value) {
        raw = ConfigLib.set(raw, key, value);
        saveTimer.restart();
    }

    function load(text) {
        const data = ConfigLib.parse(text);
        if (data === null) {
            // Keep the last good settings: an editor may save in steps.
            console.warn("config:", path, "is not a JSON object; keeping the settings in use");
            return;
        }
        for (const problem of ConfigLib.merge(data).problems)
            console.warn("config:", problem);
        raw = data;
    }

    FileView {
        id: file
        path: root.path
        watchChanges: true
        atomicWrites: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: {
            root.load(text());
            root.ready = true;
        }
        onLoadFailed: root.ready = true
        // A watch is set only on a file that exists: after the first save
        // (no file at start), set it again.
        onSaved: {
            watchChanges = false;
            watchChanges = true;
        }
        onSaveFailed: error => console.warn("config: cannot save", root.path + ":", FileViewError.toString(error))
    }

    // Writes after the last of several quick changes (a slider, clicks).
    Timer {
        id: saveTimer
        interval: 300
        onTriggered: makeDir.running = true
    }

    Process {
        id: makeDir
        command: ["install", "-d", root.dir]
        onExited: code => {
            if (code === 0)
                file.setText(ConfigLib.serialize(root.raw));
            else
                console.warn("config: cannot create", root.dir);
        }
    }
}
