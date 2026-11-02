// Network like waybar's: SSID on Wi-Fi, "eth" on wired, an icon when
// disconnected; tooltip with signal and rates; click opens iwgtk.
// (waybar's tooltip rates are 1000x too small, a waybar bug; these are not.)
import QtQuick
import Quickshell
import qs
import qs.components
import qs.services as Services
import "../lib/format.js" as Format

BarText {
    id: root

    readonly property var values: ({
            essid: Services.Network.essid,
            ifname: Services.Network.iface,
            signalStrength: Services.Network.signalStrength,
            bandwidthUpBits: Format.powFormat(Services.Network.upBits, "b/s", false),
            bandwidthDownBits: Format.powFormat(Services.Network.downBits, "b/s", false)
        })

    visible: Services.Network.ready
    text: Format.render(Theme.networkFormats[Services.Network.state], values)

    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        onClicked: Quickshell.execDetached(["iwgtk"])
    }

    Tooltip {
        target: root
        hovered: area.containsMouse

        ThemedText {
            text: Format.render(Theme.networkTooltipFormats[Services.Network.state], root.values)
        }
    }
}
