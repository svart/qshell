// Volume like waybar's pulseaudio module: icon by port and level, Bluetooth
// prefix, muted icon; tooltip is the sink description; scroll changes the
// volume by 1%; click opens pavucontrol.
import QtQuick
import Quickshell
import qs
import qs.components
import qs.services as Services
import "../lib/audio.js" as AudioLib
import "../lib/scroll.js" as Scroll

BarText {
    id: root

    property int scrollRest: 0

    text: Services.Audio.ready ? AudioLib.label({
        volume: Services.Audio.volume,
        muted: Services.Audio.muted,
        bluetooth: Services.Audio.bluetooth,
        port: Services.Audio.port
    }, Theme.audioFormats) : ""

    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        onClicked: Quickshell.execDetached(["pavucontrol"])
        onWheel: wheel => {
            const r = Scroll.steps(root.scrollRest, wheel.angleDelta.y);
            root.scrollRest = r.rest;
            Services.Audio.scroll(r.steps);
        }
    }

    Tooltip {
        target: root
        hovered: area.containsMouse && Services.Audio.description !== ""

        ThemedText {
            text: Services.Audio.description
            textFormat: Text.PlainText
        }
    }
}
