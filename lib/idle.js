// Idle settings: labels for the settings page.
.pragma library

// 0 -> "Never", 5 -> "5 min", 60 -> "1 h", 90 -> "90 min".
function minutesLabel(minutes) {
    if (minutes === 0)
        return "Never";
    if (minutes % 60 === 0)
        return (minutes / 60) + " h";
    return minutes + " min";
}

// Segmented options for the presets plus the current value when it is not
// one of them (set by hand in config.json), in order. Keys are strings.
function minuteOptions(presets, current) {
    const values = presets.indexOf(current) >= 0 ? presets.slice() : presets.concat([current]);
    values.sort((a, b) => a - b);
    return values.map(m => ({ key: String(m), label: minutesLabel(m) }));
}

// When the suspend comes relative to the lock, for one power source
// ({ lockMinutes, suspendMinutes }); "" when either is off.
function suspendNote(source) {
    if (source.lockMinutes === 0 || source.suspendMinutes === 0)
        return "";
    const after = source.suspendMinutes - source.lockMinutes;
    if (after < 0)
        return "before the lock";
    if (after === 0)
        return "with the lock";
    const h = Math.floor(after / 60);
    const m = after % 60;
    return (h ? h + " h" : "") + (h && m ? " " : "") + (m ? m + " min" : "") + " after the lock";
}
