// Default output (PipeWire sink): volume, mute, port and Bluetooth state;
// default input: mute.
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Pipewire
import "../lib/audio.js" as AudioLib

Singleton {
    id: root

    readonly property PwNode sink: Pipewire.defaultAudioSink
    readonly property bool ready: sink !== null && sink.ready && sink.audio !== null
    readonly property int volume: ready ? Math.round(sink.audio.volume * 100) : 0
    readonly property bool muted: ready && sink.audio.muted
    readonly property bool bluetooth: sink !== null && AudioLib.isBluetooth(sink.name)
    readonly property string port: sink !== null ? AudioLib.portKey((sink.properties["device.form_factor"] ?? "") + " " + sink.name) : ""
    readonly property string description: sink !== null ? sink.description : ""

    // Default input (microphone): mute state for the on-screen display.
    readonly property PwNode source: Pipewire.defaultAudioSource
    readonly property bool sourceReady: source !== null && source.ready && source.audio !== null
    readonly property bool sourceMuted: sourceReady && source.audio.muted

    // Output devices for the control center's picker (pactl knows which
    // HDMI ports are unplugged; PipeWire nodes alone do not).
    property var sinks: []

    function setVolume(percent) {
        if (ready)
            sink.audio.volume = Math.max(0, Math.min(100, percent)) / 100;
    }

    function setMuted(muted) {
        if (ready)
            sink.audio.muted = muted;
    }

    function setSourceMuted(muted) {
        if (sourceReady)
            source.audio.muted = muted;
    }

    function refreshSinks() {
        sinksProc.exec(["sh", "-c", "pactl -f json list sinks; echo; pactl get-default-sink"]);
    }

    function setDefaultSink(name) {
        Quickshell.execDetached(["pactl", "set-default-sink", name]);
    }

    Process {
        id: sinksProc
        stdout: StdioCollector {
            onStreamFinished: {
                const lines = text.trim().split("\n");
                const defaultName = lines.pop().trim();
                root.sinks = AudioLib.parseSinks(lines.join("\n"), defaultName);
            }
        }
    }

    // Scroll steps in waybar's sign (up = -1), 1% each.
    function scroll(steps) {
        if (ready && steps !== 0)
            sink.audio.volume = AudioLib.stepVolume(sink.audio.volume, steps);
    }

    // Volume and mute are only available for tracked nodes.
    PwObjectTracker {
        objects: [root.sink, root.source].filter(n => n !== null)
    }
}
