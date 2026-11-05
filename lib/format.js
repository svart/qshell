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

// Transfer rate with decimal prefixes: "512 B/s", "1.2 kB/s", "56.8 MB/s".
function rate(bytesPerSec) {
    const prefixes = ["k", "M", "G", "T"];
    if (bytesPerSec < 1000)
        return Math.round(bytesPerSec) + " B/s";
    let n = bytesPerSec / 1000;
    let i = 0;
    while (i < prefixes.length - 1 && n >= 1000) {
        n /= 1000;
        i++;
    }
    return n.toFixed(1) + " " + prefixes[i] + "B/s";
}
