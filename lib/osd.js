// On-screen display: icons and levels.
.pragma library

// Adwaita symbolic icon names (without "-symbolic").
function volumeIcon(percent, muted) {
    if (muted || percent <= 0)
        return "audio-volume-muted";
    if (percent > 100)
        return "audio-volume-overamplified";
    if (percent < 34)
        return "audio-volume-low";
    if (percent < 67)
        return "audio-volume-medium";
    return "audio-volume-high";
}

function micIcon(muted) {
    return muted ? "microphone-sensitivity-muted" : "microphone-sensitivity-high";
}

// Bar fill, 0..1 (full above 100%).
function fraction(percent) {
    return Math.max(0, Math.min(1, percent / 100));
}
