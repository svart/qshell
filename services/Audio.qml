// Default output (PipeWire sink): volume, mute, port and Bluetooth state.
pragma Singleton
import QtQuick
import Quickshell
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

    // Scroll steps in waybar's sign (up = -1), 1% each.
    function scroll(steps) {
        if (ready && steps !== 0)
            sink.audio.volume = AudioLib.stepVolume(sink.audio.volume, steps);
    }

    // Volume and mute are only available for tracked nodes.
    PwObjectTracker {
        objects: root.sink !== null ? [root.sink] : []
    }
}
