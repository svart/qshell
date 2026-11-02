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
