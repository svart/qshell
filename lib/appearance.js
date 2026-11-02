// Light/dark detection.
.pragma library

// `gsettings get org.gnome.desktop.interface color-scheme` output
// ("'prefer-dark'", "'default'", ...) or a `gsettings monitor` line.
function isDark(colorScheme) {
    return colorScheme.includes("prefer-dark");
}
