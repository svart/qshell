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

    readonly property bool onBattery: UP.UPower.onBattery
    readonly property bool charging: device.state === UP.UPowerDeviceState.Charging
    readonly property bool chargeBusy: charger.running
    readonly property bool thresholdHardware: ready && device.nativePath === "BAT0" && startAvailable && stopAvailable
    property bool startAvailable: false
    property bool stopAvailable: false
    property bool chargeEditingSupported: false
    property bool savingThresholds: false
    property string chargeMessage: ""
    property bool chargeError: false
    signal thresholdsSaved()

    // All charge operations use the existing polkit helper.
    function fullCharge() {
        if (PowerProfile.helperInstalled && !onBattery && !chargeBusy)
            charger.exec(["pkexec", PowerProfile.helper, "fullcharge"]);
    }

    function restoreLimit() {
        if (PowerProfile.helperInstalled && !chargeBusy)
            charger.exec(["pkexec", PowerProfile.helper, "setcharge"]);
    }

    function setThresholds(start, stop) {
        if (!thresholdHardware || !chargeEditingSupported || chargeBusy
            || !Number.isInteger(start) || !Number.isInteger(stop) || start < 1 || start >= stop || stop > 100)
            return;
        chargeMessage = "";
        savingThresholds = true;
        charger.exec(["pkexec", PowerProfile.helper, "set-thresholds", String(start), String(stop)]);
    }

    function refreshThresholds() {
        startFile.reload();
        limitFile.reload();
    }

    Process {
        command: [PowerProfile.helper, "supports-charge-thresholds"]
        running: PowerProfile.helperInstalled && root.thresholdHardware
        stderr: StdioCollector {}
        onExited: code => root.chargeEditingSupported = code === 0
    }

    Process {
        id: charger

        stderr: StdioCollector {
            id: chargeErrors
        }
        onExited: code => {
            root.refreshThresholds();
            if (root.savingThresholds) {
                root.savingThresholds = false;
                root.chargeError = code !== 0;
                root.chargeMessage = code === 0 ? "Charge limits saved." : chargeErrors.text.trim() || "Could not save charge limits.";
                if (code === 0)
                    root.thresholdsSaved();
            }
        }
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
        onLoaded: {
            root.reportedStart = parseInt(text()) || 0;
            root.startAvailable = true;
        }
        onLoadFailed: root.startAvailable = false
    }

    FileView {
        id: limitFile
        path: "/sys/class/power_supply/BAT0/charge_control_end_threshold"
        printErrors: false
        onLoaded: {
            root.reportedStop = parseInt(text()) || 100;
            root.stopAvailable = true;
        }
        onLoadFailed: root.stopAvailable = false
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
