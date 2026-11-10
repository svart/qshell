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

// A glass fill's opacity at the Appearance setting `level` (0-100, see
// lib/config.js): 0 clear, 50 (the default) the look's own `base`, 100
// solid; linear on each side, so a fill more opaque than another stays so
// at every level.
function glassAlpha(base, level) {
    const t = Math.max(0, Math.min(100, level)) / 50;
    return t <= 1 ? base * t : base + (1 - base) * (t - 1);
}
