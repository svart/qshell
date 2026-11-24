pragma Singleton
pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    // The viewport's [first day, end day), optionally followed by one
    // selection outside it. Empty while the dropdown is closed.
    property string request: ""
    property var days: ({})
    property var loaded: []
    property bool incomplete: false
    property bool unavailable: false

    property string pending: ""
    property string inFlight: ""
    property bool workerReady: false

    function covers(day: int): bool {
        return (day >= loaded[0] && day < loaded[1]) || day === loaded[2];
    }

    function preload(first: int, end: int) {
        if (loaded.length === 0 && pending === "" && inFlight === "")
            enqueue(first + " " + end);
    }

    function enqueue(range: string) {
        pending = range === inFlight ? "" : range;
        debounce.restart();
    }

    function dispatch() {
        if (pending === "" || inFlight !== "")
            return;
        if (!workerReady) {
            if (!worker.running) {
                watchdog.restart();
                worker.running = true;
            }
            return;
        }
        inFlight = pending;
        pending = "";
        watchdog.restart();
        worker.write(inFlight + "\n");
    }

    function received(line: string) {
        if (inFlight === "")
            return;
        watchdog.stop();
        try {
            const result = JSON.parse(line);
            days = result.days;
            incomplete = result.incomplete;
            loaded = inFlight.split(" ").map(Number);
            unavailable = false;
        } catch (_) {
            unavailable = true;
        }
        inFlight = "";
        if (!debounce.running)
            dispatch();
    }

    function failed() {
        watchdog.stop();
        workerReady = false;
        pending = inFlight = "";
        unavailable = true;
    }

    onRequestChanged: enqueue(request)

    Timer {
        id: debounce
        interval: 150
        onTriggered: root.dispatch()
    }

    Timer {
        running: root.request !== ""
        repeat: true
        interval: 60000
        onTriggered: root.enqueue(root.request)
    }

    Timer {
        id: watchdog
        interval: 10000
        onTriggered: {
            root.failed();
            worker.running = false;
        }
    }

    Process {
        id: worker
        command: ["python3", Quickshell.shellDir + "/scripts/calendar-events.py"]
        stdinEnabled: true

        onStarted: {
            root.workerReady = true;
            watchdog.stop();
            root.dispatch();
        }
        onExited: root.failed()

        stdout: SplitParser {
            onRead: line => root.received(line)
        }
    }
}
