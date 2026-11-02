// Bluetooth bar icon: off (dimmed), on, or connected; tooltip names the
// connected devices; click opens the Bluetooth popup.
import QtQuick
import qs
import qs.components
import qs.services as Services

BarText {
    id: root

    text: Services.Bluetooth.state === "off" ? Theme.bluetoothOff : Services.Bluetooth.state === "connected" ? Theme.bluetoothConnected : Theme.bluetoothOn
    color: Services.Bluetooth.state === "off" ? Theme.bluetoothIdle : Theme.foreground
    visible: Services.Bluetooth.available

    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        onClicked: Menus.toggle(popup)
    }

    BluetoothPopup {
        id: popup
        anchorItem: root
    }

    Tooltip {
        target: root
        hovered: area.containsMouse

        ThemedText {
            text: Services.Bluetooth.state === "off" ? "Bluetooth off" : Services.Bluetooth.connected.length === 0 ? "Bluetooth on" : Services.Bluetooth.connected.map(d => d.name + (d.batteryAvailable ? " (" + Math.round(d.battery * 100) + "%)" : "")).join("\n")
        }
    }
}
