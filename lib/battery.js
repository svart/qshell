// Battery label like waybar's battery module (waybar 0.15.0 battery.cpp),
// fed from UPower instead of sysfs.
.pragma library
.import "format.js" as Format

// waybar status from a UPower state name (UPowerDeviceState.toString,
// with or without spaces).
// waybar: Charging at 100% is Full; Discharging or Not charging while on AC
// is Plugged. UPower's PendingCharge is sysfs "Not charging" (TLP thresholds).
function status(upowerState, capacity, online) {
    // UPowerDeviceState.toString gives "Pending Charge", "Fully Charged".
    switch (upowerState.replace(/ /g, "")) {
    case "Charging":
        return capacity >= 100 ? "Full" : "Charging";
    case "FullyCharged":
        return "Full";
    case "Discharging":
    case "PendingDischarge":
    case "Empty":
        return online && upowerState === "Discharging" ? "Plugged" : "Discharging";
    case "PendingCharge":
        return online ? "Plugged" : "Not charging";
    default:
        return "Unknown";
    }
}

// Name of the smallest threshold the capacity is at or below ("" if none),
// e.g. { good: 95, warning: 20, critical: 10 }: 15 -> "warning".
function levelState(capacity, states) {
    let best = "";
    let bestValue = Infinity;
    for (const name in states) {
        if (capacity <= states[name] && states[name] < bestValue) {
            best = name;
            bestValue = states[name];
        }
    }
    return best;
}

// waybar formatTimeRemaining: {H} whole hours, {M} whole minutes; "" when 0h0m.
function formatTime(seconds, template) {
    const hours = Math.floor(seconds / 3600);
    const minutes = Math.floor((seconds % 3600) / 60);
    if (hours <= 0 && minutes <= 0)
        return "";
    return Format.render(template, { H: hours, M: minutes, m: String(minutes).padStart(2, "0") });
}

// info: { status, capacity, seconds }. Format lookup as waybar:
// format-<status>-<state>, format-<status>, format-<state>, format.
function label(info, formats, states) {
    const key = info.status.toLowerCase().replace(/ /g, "-");
    const state = levelState(info.capacity, states);
    const template = formats["format-" + key + "-" + state] ?? formats["format-" + key] ?? formats["format-" + state] ?? formats["format"];
    return Format.render(template, {
        icon: Format.levelIcon(info.capacity, formats.icons),
        capacity: info.capacity,
        time: formatTime(info.seconds, formats["format-time"])
    });
}

// waybar default tooltip "{timeTo}".
function tooltip(info, formats) {
    const time = formatTime(info.seconds, formats["format-time"]);
    if (time === "")
        return info.status;
    return (info.status === "Charging" ? "Full in " : "Empty in ") + time;
}

// style.css: #battery.warning:not(.charging), #battery.critical:not(.charging)
function blinking(status, state) {
    return (state === "warning" || state === "critical") && status !== "Charging";
}

// One line under the battery level in the control center. threshold: TLP's
// charge stop threshold (percent), 100 when none.
function statusLine(info, threshold) {
    const time = formatTime(info.seconds, "{H}h {M}m");
    switch (info.status) {
    case "Charging":
        return time ? "Charging \u00b7 full in " + time : "Charging";
    case "Discharging":
        return time ? "On battery \u00b7 " + time + " left" : "On battery";
    case "Full":
        return "Fully charged";
    case "Plugged":
        return threshold < 100 ? "Plugged in \u00b7 charge limit " + threshold + "%" : "Plugged in";
    case "Not charging":
        return "Not charging";
    default:
        return "";
    }
}

