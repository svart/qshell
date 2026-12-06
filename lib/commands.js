// The launcher's Commands tab: the control center's actions and the
// settings pages as launcher items (lib/launcher.js), for the shell's
// current state. services/LauncherCommands.qml runs them by key.
.pragma library

function item(key, title, subtitle, glyph, terms, extra) {
    return Object.assign({
        key: key,
        title: title,
        subtitle: subtitle,
        glyph: glyph,
        icon: "",
        terms: terms,
        kind: "command",
        group: ""
    }, extra || {});
}

// s: { dark, notifications (feature on), dnd, awake, powerHelper (the
// power helper is installed), profile ("low-power", "balanced",
// "performance"), onBattery, wallpaper (feature on) }.
function commandItems(s) {
    const mode = on => on ? "On now" : "Appearance";
    const power = (name, label) => s.profile === name ? "On now" : label;
    const out = [item("light", "Light mode", mode(!s.dark), "sun", ["appearance", "theme", "color scheme"]), item("dark", "Dark mode", mode(s.dark), "moon", ["appearance", "theme", "color scheme"])];
    if (s.notifications) {
        out.push(item("dnd", s.dnd ? "Turn off Do Not Disturb" : "Turn on Do Not Disturb", "Notifications", "bell-off", ["dnd", "notifications", "silence", "mute"]));
        out.push(item("notifications", "Notification center", "Notifications", "bell", ["notifications"]));
        out.push(item("clear-notifications", "Clear notifications", "Dismiss all", "trash", ["notifications", "dismiss"]));
    }
    out.push(item("awake", s.awake ? "Turn off Keep Awake" : "Turn on Keep Awake", "No idle lock, screen off or suspend; no sleep on lid close", "coffee", ["caffeine", "inhibit", "idle", "awake", "lid"]));
    if (s.powerHelper) {
        out.push(item("power-saver", "Power saver", power("low-power", "Power mode"), "leaf", ["power mode", "battery", "low power", "saver"]));
        out.push(item("power-balanced", "Balanced power", power("balanced", "Power mode"), "gauge", ["power mode", "balanced"]));
        if (!s.onBattery)
            out.push(item("power-performance", "Performance", power("performance", "Power mode, on AC"), "bolt", ["power mode", "performance", "fast"]));
    }
    out.push(item("lock", "Lock screen", "Session", "lock", ["lock", "session"]));
    out.push(item("sleep", "Sleep", "Session", "bed", ["suspend", "session"]));
    out.push(item("restart", "Restart", "Session", "restart", ["reboot", "session"], {
        confirm: true
    }));
    out.push(item("shutdown", "Shut down", "Session", "power", ["poweroff", "power off", "turn off", "session"], {
        confirm: true
    }));
    out.push(item("settings", "Settings", "qshell", "settings", ["preferences", "configuration", "config"]));
    out.push(item("settings-idle", "Lock and idle settings", "Settings", "lock", ["settings", "idle", "suspend", "screen off", "timeout"]));
    out.push(item("settings-clock", "Clock settings", "Settings", "clock", ["settings", "time zone", "timezone"]));
    out.push(item("settings-thresholds", "Threshold settings", "Settings", "alert-triangle", ["settings", "temperature", "disk", "battery", "warning"]));
    out.push(item("settings-appearance", "Appearance settings", "Settings", "contrast", ["settings", "opacity", "transparency", "glass"]));
    out.push(item("settings-battery", "Battery settings", "Settings", "bolt", ["settings", "charging", "charge limit", "health"]));
    out.push(item("settings-system-monitor", "System monitor settings", "Settings", "gauge", ["settings", "cpu", "gpu", "disks", "tiles"]));
    if (s.monitors)
        out.push(item("settings-monitors", "Monitor settings", "Settings", "window", ["settings", "displays", "screens", "profiles"]));
    if (s.wallpaper)
        out.push(item("settings-wallpaper", "Wallpaper", "Settings", "image", ["settings", "background", "wallpapers"]));
    return out;
}

// The settings page a "settings-<page>" command opens; "" for others.
function settingsPage(key) {
    return key.startsWith("settings-") ? key.slice("settings-".length) : "";
}
