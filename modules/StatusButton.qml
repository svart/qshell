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

    spacing: Theme.px(11)
    padding: Theme.px(10)
    open: controlCenter.visible
    accessibleName: "Status"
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

    // Low battery on battery power: the icon and percent blink on a white
    // (warning) or red (critical) background. Services.Battery.alert is ""
    // on AC.
    Item {
        id: battery

        readonly property string alert: Services.Battery.alert
        property bool blinkOn: false
        readonly property bool highlighted: alert !== "" && blinkOn
        readonly property color foreground: !highlighted ? Theme.text : alert === "critical" ? Theme.batteryCriticalText : Theme.batteryWarningText

        visible: Services.Battery.ready
        implicitWidth: batteryRow.implicitWidth
        implicitHeight: batteryRow.implicitHeight
        onAlertChanged: blinkOn = alert !== ""

        Timer {
            interval: Theme.batteryBlinkInterval
            running: battery.alert !== ""
            repeat: true
            onTriggered: battery.blinkOn = !battery.blinkOn
        }

        // Negative margins: the layout does not move when it shows.
        Rectangle {
            anchors.fill: parent
            anchors.leftMargin: -6
            anchors.rightMargin: -6
            anchors.topMargin: -3
            anchors.bottomMargin: -3
            radius: Theme.barButtonRadius - 2
            visible: battery.highlighted
            color: battery.alert === "critical" ? Theme.batteryCriticalBackground : Theme.batteryWarningBackground
        }

        RowLayout {
            id: batteryRow
            anchors.fill: parent
            spacing: Theme.px(5)

            BatteryIcon {
                size: Theme.barIconSize - 2
                level: Services.Battery.capacity
                pluggedIn: !Services.Battery.onBattery
                charging: Services.Battery.charging
                color: battery.foreground
                fillColor: battery.foreground
            }

            UiText {
                font.pixelSize: Theme.barFontSize
                text: Services.Battery.capacity + "%"
                font.weight: Font.DemiBold
                tabular: true
                color: battery.foreground
            }
        }
    }
}
