// One set of GPU engine counters and two minutes of samples shared by all bars.
pragma Singleton
import QtQuick
import Quickshell
import qs
import "../lib/graph.js" as Graph

Singleton {
    id: root

    readonly property string error: backend.status === Loader.Error ? "Could not load the GPU sampler. Run make build-gpu-monitor and restart QShell." : sampleError
    readonly property var nativeBackend: backend.item
    property string sampleError: ""
    property var engines: []
    // Keep the settings delegates stable when the usage samples change.
    readonly property string engineNames: engines.map(engine => engine.name).join(" ")
    readonly property var hiddenEngines: Config.values.systemMonitor.hiddenGpuEngines
    readonly property var visibleEngines: engines.filter(engine => !hiddenEngines.includes(engine.name))

    readonly property var engineLabels: ({
        rcs: "Render",
        bcs: "Copy",
        vcs: "Video",
        vecs: "Enhance",
        ccs: "Compute"
    })

    function engineLabel(name) {
        const parts = /^([a-z]+)(\d+)$/.exec(name);
        const label = parts && engineLabels[parts[1]];
        if (!label)
            return name;
        const number = Number(parts[2]) + 1;
        return number > 1 || parts[1] === "vcs" ? label + " " + number : label;
    }

    function sample() {
        const result = nativeBackend.sample();
        const samples = result.engines ?? [];
        engines = samples.map(sample => ({
                    label: engineLabel(sample.name),
                    usage: sample.percent,
                    history: sample.percent === undefined ? [] : Graph.push(engines.find(engine => engine.name === sample.name)?.history ?? [], sample.percent, 60),
                    name: sample.name
                }));
        const errors = [...new Set(samples.map(sample => sample.error).filter(reason => reason))];
        sampleError = result.error ?? errors.join(" ");
    }

    Loader {
        id: backend

        source: "file://" + Quickshell.shellPath(".build/gpu-monitor/qml/Backend.qml")
        onLoaded: root.sample()
    }

    Timer {
        interval: 2000
        running: backend.status === Loader.Ready
        repeat: true
        onTriggered: root.sample()
    }
}
