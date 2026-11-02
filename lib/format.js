// Pure formatting helpers shared by modules. No QML or Quickshell imports.
.pragma library

// Integer percentage of part in total, clamped to 0..100; 0 when total is not positive.
function percent(part, total) {
    if (!(total > 0))
        return 0;
    return Math.max(0, Math.min(100, Math.round(part * 100 / total)));
}

// Fill a waybar-style format: "{icon} {volume}%" with { icon, volume }.
// Unknown fields are left as they are.
function render(template, values) {
    return template.replace(/\{(\w+)\}/g, (m, key) => key in values ? String(values[key]) : m);
}

// waybar ALabel::getIcon: icon index = percent / (100 / count) in integer
// math, clamped to the list.
function levelIcon(percent, icons) {
    if (icons.length === 0)
        return "";
    const index = Math.floor(percent / Math.floor(100 / icons.length));
    return icons[Math.max(0, Math.min(icons.length - 1, index))];
}

// waybar pow_format: one decimal, k/M/G/T/P prefixes, base 1000, or 1024
// with an "i" (KiB, MiB, ...) when binary.
function powFormat(value, unit, binary) {
    const base = binary ? 1024 : 1000;
    const prefixes = ["", "k", "M", "G", "T", "P"];
    let n = value;
    let pow = 0;
    while (pow < prefixes.length - 1 && n / base >= 1) {
        n /= base;
        pow++;
    }
    const prefix = prefixes[pow] + (binary && pow > 0 ? "i" : "");
    return n.toFixed(1) + prefix + unit;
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
