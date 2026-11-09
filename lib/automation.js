// Desktop automation (deskctl) for the bar indicator: is input forbidden,
// was the session driven lately, do nested niri desktops run.
.pragma library

// Unix ms from deskctl's session.last ("1794253488321\n"); 0 if not a time.
function parseMs(text) {
    const s = String(text || "").trim();
    if (!/^[0-9]+$/.test(s))
        return 0;
    return Number(s);
}

// The session counts as driven while the last command is at most
// `windowMs` old. A mark from the future (clock change) counts as now.
function sessionActive(lastMs, nowMs, windowMs) {
    return lastMs > 0 && nowMs - lastMs <= windowMs;
}

// Nested niri desktops: windows of the session with app_id "niri"
// (niri.js keeps windows as a map by id).
function nestedCount(windows) {
    let n = 0;
    for (const id in windows || {}) {
        if (windows[id] && windows[id].app_id === "niri")
            n++;
    }
    return n;
}

// What the bar shows, most important first: "forbidden" (stop file),
// "session" (the user's desktop is driven), "nested", or "" (nothing).
function state(forbidden, sessionActive, nested) {
    if (forbidden)
        return "forbidden";
    if (sessionActive)
        return "session";
    if (nested > 0)
        return "nested";
    return "";
}
