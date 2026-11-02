// Battery label like waybar's battery module (waybar 0.15.0 battery.cpp),
// fed from UPower instead of sysfs.
.pragma library
.import "format.js" as Format

// waybar status from a UPower state name (UPowerDeviceState.toString).
// waybar: Charging at 100% is Full; Discharging or Not charging while on AC
// is Plugged. UPower's PendingCharge is sysfs "Not charging" (TLP thresholds).
function status(upowerState, capacity, online) {
    switch (upowerState) {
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
