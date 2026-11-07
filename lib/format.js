// Pure formatting helpers shared by modules. No QML or Quickshell imports.
.pragma library

// Fill a waybar-style format: "{icon} {volume}%" with { icon, volume }.
// Unknown fields are left as they are.
function render(template, values) {
    return template.replace(/\{(\w+)\}/g, (m, key) => key in values ? String(values[key]) : m);
}

// Name of the largest threshold the value has reached ("" if none), for
// states where higher is worse: { warning: 80, critical: 90 }: 85 -> "warning".
function stateAtLeast(value, states) {
    let best = "";
    let bestValue = -Infinity;
    for (const name in states) {
        if (value >= states[name] && states[name] > bestValue) {
            best = name;
            bestValue = states[name];
        }
    }
    return best;
}

// Segments for a threshold setting ({ key, label, enabled }): the presets
// plus the current value when it is not one of them (a hand edit), in
// order. Values outside [min, max] are disabled: they would break the
// order of a warning and a critical threshold.
function thresholdOptions(presets, current, unit, min, max) {
    const values = presets.indexOf(current) >= 0 ? presets.slice() : presets.concat([current]);
    values.sort((a, b) => a - b);
    return values.map(v => ({ key: String(v), label: v + " " + unit, enabled: v >= min && v <= max }));
}

// Transfer rate, given in bytes per second, shown in bits per second with
// decimal prefixes: "512 bit/s", "1.2 kbit/s", "56.8 Mbit/s".
function rate(bytesPerSec) {
    const prefixes = ["k", "M", "G", "T"];
    const bits = bytesPerSec * 8;
    if (bits < 999.5)
        return Math.round(bits) + " bit/s";
    let n = bits / 1000;
    let i = 0;
    // 999.95 would print as "1000.0": move up a prefix before that.
    while (i < prefixes.length - 1 && n >= 999.95) {
        n /= 1000;
        i++;
    }
    return n.toFixed(1) + " " + prefixes[i] + "bit/s";
}
