// Wi-Fi, Bluetooth (when on), volume and battery in one button; click
// opens the control center.
import QtQuick
import QtQuick.Layouts
import qs
import qs.components
import qs.services as Services
import "../lib/iconpaths.js" as IconPaths

BarButton {
    id: root

    spacing: 11
    padding: 10
    active: controlCenter.visible
    onClicked: Menus.toggle(controlCenter)

    ControlCenter {
        id: controlCenter
        anchorItem: root
    }

    Icon {
        size: Theme.barIconSize
        name: Services.Network.state === "wifi" ? IconPaths.wifiIcon(Services.Network.signalStrength) : Services.Network.state === "ethernet" ? "ethernet" : "wifi-off"
        color: Services.Network.state === "disconnected" ? Theme.textSecondary : Theme.text
    }

    Icon {
        size: Theme.barIconSize
        visible: Features.bluetooth && Services.Bluetooth.enabled
        name: "bluetooth"
    }

    Icon {
        size: Theme.barIconSize
        visible: Services.Audio.ready
        name: IconPaths.volumeIcon(Services.Audio.volume, Services.Audio.muted)
    }

    RowLayout {
        visible: Services.Battery.ready
        spacing: 5

        BatteryIcon {
            size: Theme.barIconSize - 2
            level: Services.Battery.capacity
            charging: Services.Battery.status === "Charging"
        }

        UiText {
            text: Services.Battery.capacity + "%"
            font.weight: Font.DemiBold
            tabular: true
        }
    }
}
