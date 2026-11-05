// Light/dark detection.
.pragma library

// `gsettings get org.gnome.desktop.interface color-scheme` output
// ("'prefer-dark'", "'default'", ...) or a `gsettings monitor` line.
function isDark(colorScheme) {
    return colorScheme.includes("prefer-dark");
}

function isMode(mode) {
    return mode === "dark" || mode === "light" || mode === "auto";
}

function serializeState(mode) {
    return JSON.stringify({ version: 1, mode: mode });
}

// Saved mode, or "" for a missing, unreadable or unknown state file.
function parseState(text) {
    try {
        const data = JSON.parse(text);
        return data && data.version === 1 && isMode(data.mode) ? data.mode : "";
    } catch (e) {
        return "";
    }
}
