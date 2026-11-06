// Light/dark: the system color scheme (org.gnome.desktop.interface color-scheme).
.pragma library

// `gsettings get org.gnome.desktop.interface color-scheme` output
// ("'prefer-dark'", "'default'", ...) or a `gsettings monitor` line.
function isDark(colorScheme) {
    return colorScheme.includes("prefer-dark");
}

function isMode(mode) {
    return mode === "dark" || mode === "light";
}

// The color-scheme value for a mode, as GNOME's Appearance panel writes it:
// light is "default" (no preference), which apps show as light.
function colorScheme(mode) {
    return mode === "dark" ? "prefer-dark" : "default";
}
