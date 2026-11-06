// Stroke icons for the bar and dropdowns: SVG path data on a 24x24 grid,
// drawn by components/Icon.qml with round caps and joins. `stroke` paths are
// outlined, `fill` paths are filled (both in the icon color).
.pragma library

const ICONS = {
    "wifi": { stroke: "M5 12.55a11 11 0 0 1 14.08 0 M1.42 9a16 16 0 0 1 21.16 0 M8.53 16.11a6 6 0 0 1 6.95 0 M12 20h.01" },
    "wifi-2": { stroke: "M5 12.55a11 11 0 0 1 14.08 0 M8.53 16.11a6 6 0 0 1 6.95 0 M12 20h.01" },
    "wifi-1": { stroke: "M8.53 16.11a6 6 0 0 1 6.95 0 M12 20h.01" },
    "wifi-off": { stroke: "M1 1l22 22 M16.72 11.06A10.94 10.94 0 0 1 19 12.55 M5 12.55a10.94 10.94 0 0 1 5.17-2.39 M10.71 5.05A16 16 0 0 1 22.58 9 M1.42 9a15.91 15.91 0 0 1 4.7-2.88 M8.53 16.11a6 6 0 0 1 6.95 0 M12 20h.01" },
    "ethernet": { stroke: "M9 2h6v6H9z M3 16h6v6H3z M15 16h6v6h-6z M12 8v4 M6 16v-4h12v4" },
    "bluetooth": { stroke: "M6.5 6.5L17.5 17.5L12 23V1l5.5 5.5L6.5 17.5" },
    "volume-0": { stroke: "M11 5L6 9H2v6h4l5 4V5z" },
    "volume-1": { stroke: "M11 5L6 9H2v6h4l5 4V5z M15.54 8.46a5 5 0 0 1 0 7.07" },
    "volume-2": { stroke: "M11 5L6 9H2v6h4l5 4V5z M15.54 8.46a5 5 0 0 1 0 7.07 M19.07 4.93a10 10 0 0 1 0 14.14" },
    "volume-mute": { stroke: "M11 5L6 9H2v6h4l5 4V5z M23 9l-6 6 M17 9l6 6" },
    "bell": { stroke: "M18 8A6 6 0 0 0 6 8c0 7-3 9-3 9h18s-3-2-3-9 M13.73 21a2 2 0 0 1-3.46 0" },
    "bell-off": { stroke: "M13.73 21a2 2 0 0 1-3.46 0 M18.63 13A17.89 17.89 0 0 1 18 8 M6.26 6.26A5.86 5.86 0 0 0 6 8c0 7-3 9-3 9h14 M18 8a6 6 0 0 0-9.33-5 M1 1l22 22" },
    "cpu": { stroke: "M8 6h8a2 2 0 0 1 2 2v8a2 2 0 0 1-2 2H8a2 2 0 0 1-2-2V8a2 2 0 0 1 2-2z M9 2v4 M15 2v4 M9 18v4 M15 18v4 M2 9h4 M2 15h4 M18 9h4 M18 15h4" },
    "memory": { stroke: "M5 7h14a2 2 0 0 1 2 2v6a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2V9a2 2 0 0 1 2-2z M7 7V5 M11 7V5 M15 7V5 M7 17v2 M11 17v2 M15 17v2" },
    "thermometer": { stroke: "M14 14.76V4a2 2 0 0 0-4 0v10.76a4 4 0 1 0 4 0z" },
    "disk": { stroke: "M4 5a8 3 0 1 0 16 0a8 3 0 1 0-16 0 M4 5v14c0 1.66 3.58 3 8 3s8-1.34 8-3V5 M4 12c0 1.66 3.58 3 8 3s8-1.34 8-3" },
    "sun": { stroke: "M12 8a4 4 0 1 0 0 8a4 4 0 1 0 0-8 M12 2v2 M12 20v2 M4.93 4.93l1.41 1.41 M17.66 17.66l1.41 1.41 M2 12h2 M20 12h2 M4.93 19.07l1.41-1.41 M17.66 6.34l1.41-1.41" },
    "moon": { stroke: "M21 12.79A9 9 0 1 1 11.21 3 7 7 0 0 0 21 12.79z" },
    "contrast": { stroke: "M12 3a9 9 0 1 0 0 18a9 9 0 1 0 0-18z", fill: "M12 3a9 9 0 0 1 0 18z" },
    "mic": { stroke: "M12 2a3 3 0 0 0-3 3v6a3 3 0 0 0 6 0V5a3 3 0 0 0-3-3z M19 10v1a7 7 0 0 1-14 0v-1 M12 19v3" },
    "mic-off": { stroke: "M1 1l22 22 M9 9v2a3 3 0 0 0 5.12 2.12 M15 9.34V5a3 3 0 0 0-5.94-.6 M17 16.95A7 7 0 0 1 5 11v-1 M19 10v1a7 7 0 0 1-.11 1.23 M12 19v3" },
    "clock": { stroke: "M12 2a10 10 0 1 0 0 20a10 10 0 1 0 0-20z M12 6v6l4 2" },
    "plus": { stroke: "M12 5v14 M5 12h14" },
    "search": { stroke: "M11 4a7 7 0 1 0 0 14a7 7 0 1 0 0-14z M20 20l-4.35-4.35" },
    "trash": { stroke: "M3 6h18 M8 6V4a2 2 0 0 1 2-2h4a2 2 0 0 1 2 2v2 M19 6l-1 14a2 2 0 0 1-2 2H8a2 2 0 0 1-2-2L5 6 M10 11v6 M14 11v6" },
    "lock": { stroke: "M7 11h10a2 2 0 0 1 2 2v6a2 2 0 0 1-2 2H7a2 2 0 0 1-2-2v-6a2 2 0 0 1 2-2z M8 11V7a4 4 0 0 1 8 0v4" },
    "settings": { stroke: "M12 9a3 3 0 1 0 0 6a3 3 0 1 0 0-6z M19.4 15a1.65 1.65 0 0 0 .33 1.82l.06.06a2 2 0 0 1 0 2.83 2 2 0 0 1-2.83 0l-.06-.06a1.65 1.65 0 0 0-1.82-.33 1.65 1.65 0 0 0-1 1.51V21a2 2 0 0 1-2 2 2 2 0 0 1-2-2v-.09A1.65 1.65 0 0 0 9 19.4a1.65 1.65 0 0 0-1.82.33l-.06.06a2 2 0 0 1-2.83 0 2 2 0 0 1 0-2.83l.06-.06a1.65 1.65 0 0 0 .33-1.82 1.65 1.65 0 0 0-1.51-1H3a2 2 0 0 1-2-2 2 2 0 0 1 2-2h.09A1.65 1.65 0 0 0 4.6 9a1.65 1.65 0 0 0-.33-1.82l-.06-.06a2 2 0 0 1 0-2.83 2 2 0 0 1 2.83 0l.06.06a1.65 1.65 0 0 0 1.82.33H9a1.65 1.65 0 0 0 1-1.51V3a2 2 0 0 1 2-2 2 2 0 0 1 2 2v.09a1.65 1.65 0 0 0 1 1.51 1.65 1.65 0 0 0 1.82-.33l.06-.06a2 2 0 0 1 2.83 0 2 2 0 0 1 0 2.83l-.06.06a1.65 1.65 0 0 0-.33 1.82V9a1.65 1.65 0 0 0 1.51 1H21a2 2 0 0 1 2 2 2 2 0 0 1-2 2h-.09a1.65 1.65 0 0 0-1.51 1z" },
    "alert-triangle": { stroke: "M10.29 3.86L1.82 18a2 2 0 0 0 1.71 3h16.94a2 2 0 0 0 1.71-3L13.71 3.86a2 2 0 0 0-3.42 0z M12 9v4 M12 17h.01" },
    "coffee": { stroke: "M18 8h1a4 4 0 0 1 0 8h-1 M2 8h16v9a4 4 0 0 1-4 4H6a4 4 0 0 1-4-4V8z M6 1v3 M10 1v3 M14 1v3" },
    "power": { stroke: "M18.36 6.64a9 9 0 1 1-12.73 0 M12 2v10" },
    "restart": { stroke: "M23 4v6h-6 M20.49 15a9 9 0 1 1-2.12-9.36L23 10" },
    "chevron-left": { stroke: "M15 18l-6-6 6-6" },
    "chevron-right": { stroke: "M9 18l6-6-6-6" },
    "chevron-down": { stroke: "M6 9l6 6 6-6" },
    "x": { stroke: "M18 6L6 18 M6 6l12 12" },
    "check": { stroke: "M20 6L9 17l-5-5" },
    "media": { stroke: "M9 18V5l12-2v13 M6 21a3 3 0 1 0 0-6a3 3 0 1 0 0 6z M18 19a3 3 0 1 0 0-6a3 3 0 1 0 0 6z" },
    "bolt": { fill: "M13 2L3 14h8l-1 8 10-12h-8z" },
    "play": { fill: "M6 4l14 8-14 8z" },
    "pause": { fill: "M6 4h4v16H6z M14 4h4v16h-4z" },
    "previous": { fill: "M19 20L9 12l10-8z M5 5h2v14H5z" },
    "next": { fill: "M5 4l10 8-10 8z M17 5h2v14h-2z" }
};

// { stroke, fill } path data for an icon name; empty strings when unknown.
function paths(name) {
    const icon = ICONS[name] || {};
    return { stroke: icon.stroke || "", fill: icon.fill || "" };
}

function names() {
    return Object.keys(ICONS);
}

// Wi-Fi icon for a signal strength in percent.
function wifiIcon(percent) {
    if (percent >= 67)
        return "wifi";
    if (percent >= 34)
        return "wifi-2";
    return "wifi-1";
}

// Volume icon for a volume in percent and mute state.
function volumeIcon(percent, muted) {
    if (muted || percent <= 0)
        return "volume-mute";
    if (percent < 34)
        return "volume-0";
    if (percent < 67)
        return "volume-1";
    return "volume-2";
}
