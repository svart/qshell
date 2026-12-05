// Laptop battery from UPower (event-driven; waybar polls sysfs every 60 s).
// Time estimates are UPower's, so they can differ from waybar's by a minute.
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs
// Qualified: the module has its own PowerProfile type, which would hide
// this directory's PowerProfile singleton.
import Quickshell.Services.UPower as UP
import "../lib/battery.js" as BatteryLib

Singleton {
    id: root

    // Capacity at or below which the level is "warning" or "critical"
    // (settings window, Thresholds page).
    readonly property var states: Config.values.thresholds.battery

    // The laptop battery itself: UPower's aggregate displayDevice reports
    // "Unknown" while TLP holds the battery at its charge limit (the battery
    // says pending-charge). var: the linter does not know ObjectModel's values.
    readonly property var devicesModel: UP.UPower.devices
    readonly property UP.UPowerDevice device: devicesModel.values.find(d => d.isLaptopBattery) ?? UP.UPower.displayDevice
    readonly property bool ready: device.ready && device.isLaptopBattery
    readonly property int capacity: Math.round(device.percentage * 100)
    readonly property string status: BatteryLib.status(UP.UPowerDeviceState.toString(device.state), capacity, !UP.UPower.onBattery)
    // Seconds until full or empty; 0 when unknown or not applicable.
    readonly property int seconds: status === "Charging" ? device.timeToFull : status === "Discharging" ? device.timeToEmpty : 0
    readonly property string level: BatteryLib.levelState(capacity, states)
    // The level while on battery power ("warning", "critical"), else "".
    readonly property string alert: ready && UP.UPower.onBattery ? level : ""
    // TLP's charge stop threshold (100 = none, or a full charge until AC is
    // unplugged).
    property string batteryPlatform: ""
    property int reportedStart: 0
    property int reportedStop: 100
    readonly property int chargeLimit: BatteryLib.chargeLimit(batteryPlatform, reportedStart, reportedStop)
    readonly property bool fullCharging: chargeLimit >= 100 && !UP.UPower.onBattery

    // Through PowerProfile's root helper: fullcharge lifts the limit until AC
    // is unplugged (TLP's RESTORE_THRESHOLDS_ON_BAT), setcharge applies the
    // configured limit again at once.
    function fullCharge() {
        if (PowerProfile.helperInstalled && !UP.UPower.onBattery)
            charger.exec(["pkexec", PowerProfile.helper, "fullcharge"]);
    }

    function restoreLimit() {
        if (PowerProfile.helperInstalled)
            charger.exec(["pkexec", PowerProfile.helper, "setcharge"]);
    }

    function refreshThresholds() {
        startFile.reload();
        limitFile.reload();
    }

    Process {
        id: charger
        onExited: root.refreshThresholds()
    }

    FileView {
        path: "/sys/class/dmi/id/product_version"
        printErrors: false
        onLoaded: root.batteryPlatform = text().trim()
    }

    FileView {
        id: startFile
        path: "/sys/class/power_supply/BAT0/charge_control_start_threshold"
        printErrors: false
        onLoaded: root.reportedStart = parseInt(text()) || 0
    }

    FileView {
        id: limitFile
        path: "/sys/class/power_supply/BAT0/charge_control_end_threshold"
        printErrors: false
        onLoaded: root.reportedStop = parseInt(text()) || 100
    }

    // TLP restores the limit on unplug from its udev rule, after UPower may
    // already have reported the change: read again a moment later.
    Connections {
        target: UP.UPower
        function onOnBatteryChanged() {
            limitRecheck.restart();
        }
    }

    Timer {
        id: limitRecheck
        interval: 3000
        onTriggered: root.refreshThresholds()
    }
}
