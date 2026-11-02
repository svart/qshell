// On-screen display state: what to show and whether it is showing. Watches
// Services.Audio (volume, mute, microphone mute) and Services.Backlight;
// the keys stay bound in niri to pactl and brightnessctl, so they work even
// when the shell is down. modules/Osd.qml draws it; notification popups
// move down while it shows (same corner).
pragma Singleton
import QtQuick
import Quickshell
import qs

Singleton {
    id: root

    // "volume", "brightness" or "mic"
    property string kind: "volume"
    property bool shown: false
    // Values settle while the services start; changes before that are not
    // user actions.
    property bool armed: false

    function show(newKind) {
        if (!armed)
            return;
        kind = newKind;
        shown = true;
        hideTimer.restart();
    }

    Timer {
        interval: 1500
        running: true
        onTriggered: root.armed = true
    }

    Timer {
        id: hideTimer
        interval: Theme.osdDuration
        onTriggered: root.shown = false
    }

    Connections {
        target: Audio

        function onVolumeChanged() {
            root.show("volume");
        }

        function onMutedChanged() {
            root.show("volume");
        }

        function onSourceMutedChanged() {
            root.show("mic");
        }
    }

    Connections {
        target: Backlight

        function onPercentChanged() {
            if (Backlight.ready)
                root.show("brightness");
        }
    }
}
