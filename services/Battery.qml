// Laptop battery from UPower (event-driven; waybar polls sysfs every 60 s).
// Time estimates are UPower's, so they can differ from waybar's by a minute.
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.UPower
import "../lib/battery.js" as BatteryLib

Singleton {
    id: root

    // waybar "states" from the battery config.
    readonly property var states: ({
            good: 95,
            warning: 20,
            critical: 10
        })

    // The laptop battery itself: UPower's aggregate displayDevice reports
    // "Unknown" while TLP holds the battery at its charge limit (the battery
    // says pending-charge). var: the linter does not know ObjectModel's values.
    readonly property var devicesModel: UPower.devices
    readonly property UPowerDevice device: devicesModel.values.find(d => d.isLaptopBattery) ?? UPower.displayDevice
    readonly property bool ready: device.ready && device.isLaptopBattery
    readonly property int capacity: Math.round(device.percentage * 100)
    readonly property string status: BatteryLib.status(UPowerDeviceState.toString(device.state), capacity, !UPower.onBattery)
    // Seconds until full or empty; 0 when unknown or not applicable.
    readonly property int seconds: status === "Charging" ? device.timeToFull : status === "Discharging" ? device.timeToEmpty : 0
    readonly property string level: BatteryLib.levelState(capacity, states)
    readonly property bool blinking: BatteryLib.blinking(status, level)
    // TLP's charge stop threshold (100 = none).
    property int chargeLimit: 100

    FileView {
        path: "/sys/class/power_supply/BAT0/charge_control_end_threshold"
        printErrors: false
        onLoaded: root.chargeLimit = parseInt(text()) || 100
    }
}
