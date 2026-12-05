// Battery status from UPower (status rules from waybar 0.15.0 battery.cpp)
// and the control center's battery time.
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

// The Edge E330 reports the start threshold again after TLP restores the
// firmware defaults (96/100). See the ThinkPad entry in third-party-bugs.md.
function chargeLimit(model, start, stop) {
    return model === "ThinkPad Edge E330" && start === 96 && stop === 96 ? 100 : stop;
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

// Time label in the control center battery row: "" when unknown or when the
// battery is neither charging nor discharging.
function timeLine(info) {
    const time = formatTime(info.seconds, "{H}h {M}m");
    if (!time)
        return "";
    switch (info.status) {
    case "Charging":
        return time + " to full";
    case "Discharging":
        return time + " left";
    default:
        return "";
    }
}

