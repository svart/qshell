// Save and restore placement through the niri event stream and ID-targeted actions.
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs
import "../lib/displays.js" as Displays
import "../lib/windowplacement.js" as Placement

Singleton {
    id: root

    readonly property var apps: Config.values.windowPlacement.apps
    readonly property var screens: Quickshell.screens.filter(screen => screen.width > 0 && screen.height > 0).map(screen => ({
        name: screen.name,
        model: screen.model,
        serial: screen.serialNumber,
        width: screen.width,
        height: screen.height
    }))
    readonly property string stateDir: (Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state") + "/qshell"
    property bool ready: false
    property bool directoryReady: false
    property var records: new Map()
    property var tracked: new Map()
    property var queue: []
    property var activeJob: null

    function tracksApp(appId) {
        if (Placement.matchesApp(apps, appId))
            return true;
        return !!appId && apps.length > 0 && Placement.matchesApp(apps, appId, DesktopEntries.heuristicLookup(appId)?.id);
    }

    function monitorFor(window) {
        return Placement.monitorFor(window, Niri.state.workspaces, screens);
    }

    function load(text) {
        records = Placement.readRecords(text);
        ready = true;
        resync();
    }

    function resync() {
        for (const [id, entry] of tracked) {
            if (!tracksApp(entry.app))
                tracked.delete(id);
        }
        for (const window of Object.values(Niri.state.windows))
            observe(window, true);
    }

    function observe(window, existing) {
        if (!ready || !window || !tracksApp(window.app_id))
            return;
        let entry = tracked.get(window.id);
        if (!entry || entry.app !== window.app_id) {
            entry = { app: window.app_id, mode: "", wasFloating: existing, wasTiled: existing };
            tracked.set(window.id, entry);
        }
        const mode = window.is_floating ? "floating" : "tiled";
        if (entry.mode !== mode) {
            entry.job = null;
            entry.sample = null;
            entry.firstTiling = mode === "tiled" && entry.mode === "floating" && !entry.wasTiled;
            entry.restore = mode === "floating" ? !entry.wasFloating : !entry.wasTiled || entry.mode === "floating";
            entry.mode = mode;
            entry.wasFloating = entry.wasFloating || mode === "floating";
            entry.wasTiled = entry.wasTiled || mode === "tiled";
        }
        const sample = Placement.sample(window, monitorFor(window));
        if (!sample || entry.job)
            return;

        const saved = mode === "tiled" && entry.tiled ? entry.tiled : records.get(entry.app)?.[mode];
        if (entry.restore) {
            entry.restore = false;
            if (saved || entry.firstTiling) {
                entry.job = { id: window.id, entry, mode, saved, firstTiling: entry.firstTiling };
                queue.push(entry.job);
                Qt.callLater(nextJob);
                return;
            }
        }
        capture(entry, sample, !entry.sample && !!saved);
    }

    function capture(entry, sample, keepSaved) {
        if (JSON.stringify(entry.sample) === JSON.stringify(sample))
            return;
        const previous = entry.sample?.monitor;
        entry.sample = sample;
        // A disconnect migrates the workspace. Keep the saved monitor until
        // the user moves or resizes the window on the remaining output.
        if (keepSaved || (previous && previous.name !== sample.monitor.name && !Displays.findMonitor(previous, screens)))
            return;
        if (entry.mode === "tiled")
            entry.tiled = sample;
        const modes = records.get(entry.app) || {};
        if (JSON.stringify(modes[entry.mode]) !== JSON.stringify(sample)) {
            modes[entry.mode] = sample;
            records.set(entry.app, modes);
            saveTimer.restart();
        }
    }

    function jobWindow(job) {
        return tracked.get(job.id) === job.entry && job.entry.job === job ? Niri.state.windows[job.id] : null;
    }

    function nextJob() {
        while (!activeJob && queue.length) {
            const job = queue.shift();
            const window = jobWindow(job);
            const current = window && monitorFor(window);
            if (!current) {
                if (window) {
                    job.entry.job = null;
                    job.entry.restore = true;
                }
                continue;
            }

            job.plan = Placement.plan(job.saved, current, screens, job.mode, job.firstTiling);
            job.commands = [];
            if (job.plan.output !== current.name)
                job.commands.push(["move-window-to-monitor", job.plan.output]);
            if (job.mode === "floating" || Placement.ownsColumn(window, Object.values(Niri.state.windows))) {
                job.commands.push(["set-window-width", job.plan.size[0]], ["set-window-height", job.plan.size[1]]);
            }
            activeJob = job;
            advance();
        }
    }

    function send(job, action, args) {
        command.exec(["niri", "msg", "action", action, "--id", String(job.id)].concat(args));
    }

    function advance() {
        const job = activeJob;
        if (!jobWindow(job)) {
            finish();
            return;
        }
        if (job.commands.length) {
            const [action, value] = job.commands.shift();
            send(job, action, [value]);
        } else {
            // The IPC reply acknowledges the action. The client may commit
            // its new size later, and niri clamps position against that size.
            job.deadline = Date.now() + 600;
            settle.start();
        }
    }

    function place() {
        const job = activeJob;
        const window = jobWindow(job);
        const monitor = window && monitorFor(window);
        if (!monitor || monitor.name !== job.plan.output) {
            finish();
            return;
        }
        const plan = job.plan;
        if (plan.position) {
            const size = window.layout?.window_size;
            if ((!size || size.some((value, i) => String(value) !== plan.size[i])) && Date.now() < job.deadline) {
                settle.start();
                return;
            }
            const delta = Placement.moveDelta(plan.position, window.layout, monitor, plan.fit);
            if (delta) {
                const relative = value => (value < 0 ? "" : "+") + String(value);
                job.placed = true;
                send(job, "move-floating-window", ["--x=" + relative(delta[0]), "--y=" + relative(delta[1])]);
                return;
            }
        } else if (plan.center) {
            job.placed = true;
            send(job, "center-window", []);
            return;
        }
        finish();
    }

    function finish() {
        const job = activeJob;
        const window = jobWindow(job);
        activeJob = null;
        if (window) {
            const entry = job.entry;
            entry.job = null;
            if (job.mode === "tiled" && job.saved)
                entry.tiled = job.saved;
            const sample = Placement.sample(window, monitorFor(window));
            if (sample)
                capture(entry, sample, !!job.saved);
        }
        Qt.callLater(nextJob);
    }

    function save() {
        if (directoryReady)
            stateFile.setText(Placement.serialize(records));
        else
            makeDirectory.running = true;
    }

    onAppsChanged: if (ready) resync()
    onScreensChanged: if (ready) resync()

    Connections {
        target: Niri

        function onEventReceived(event) {
            if (!root.ready || root.apps.length === 0)
                return;
            if (event.WindowsChanged) {
                root.tracked.clear();
                root.queue = [];
                root.resync();
            } else if (event.WindowOpenedOrChanged) {
                // Use the reduced JS state so nested geometry is a JS array
                // on this path as well as on WindowLayoutsChanged.
                root.observe(Niri.state.windows[event.WindowOpenedOrChanged.window.id], false);
            } else if (event.WindowClosed) {
                root.tracked.delete(event.WindowClosed.id);
            } else if (event.WindowLayoutsChanged) {
                for (const [id] of event.WindowLayoutsChanged.changes)
                    root.observe(Niri.state.windows[id], false);
            } else if (event.WorkspacesChanged) {
                root.resync();
            }
        }
    }

    Process {
        id: command

        onExited: code => {
            if (code !== 0) {
                console.warn("window placement: niri action failed");
                root.finish();
            } else if (root.activeJob.placed) {
                afterMove.start();
            } else {
                Qt.callLater(root.advance);
            }
        }
    }

    Timer {
        id: settle
        interval: 100
        onTriggered: root.place()
    }

    Timer {
        id: afterMove
        interval: 100
        onTriggered: root.finish()
    }

    FileView {
        id: stateFile
        path: root.stateDir + "/window-placement.json"
        atomicWrites: true
        printErrors: false
        onLoaded: root.load(text())
        onLoadFailed: root.load("")
        onSaveFailed: error => console.warn("window placement: cannot save:", FileViewError.toString(error))
    }

    Timer {
        id: saveTimer
        interval: 250
        onTriggered: root.save()
    }

    Process {
        id: makeDirectory
        command: ["install", "-d", "-m", "700", root.stateDir]
        onExited: code => {
            root.directoryReady = code === 0;
            if (root.directoryReady)
                root.save();
            else
                console.warn("window placement: cannot create state directory");
        }
    }
}
