// Helpers for notification popups.
.pragma library

const LINK_SCHEMES = /^(https?:|mailto:)/i;

// Body markup from any app, made safe for Text.StyledText: keeps <b>, <i>,
// <u>, <br> and <a href> with http(s)/mailto targets; drops every other tag
// (keeping its text), all attributes, and <img> (it would fetch remote URLs).
// Newlines become <br>.
function sanitizeBody(markup) {
    const withBreaks = markup.replace(/\r?\n/g, "<br>");
    return withBreaks.replace(/<\s*(\/?)\s*([a-zA-Z]+)([^>]*)>/g, (tag, close, name, attrs) => {
        const n = name.toLowerCase();
        if (n === "b" || n === "i" || n === "u")
            return "<" + close + n + ">";
        if (n === "br")
            return close ? "" : "<br>";
        if (n === "a") {
            if (close)
                return "</a>";
            const href = /href\s*=\s*("([^"]*)"|'([^']*)')/i.exec(attrs);
            const url = href ? (href[2] ?? href[3]) : "";
            return LINK_SCHEMES.test(url) ? "<a href=\"" + url + "\">" : "";
        }
        return "";
    }).replace(/<\/a>/g, (m, offset, s) => {
        // Drop a closing </a> whose opening tag was dropped.
        const before = s.slice(0, offset);
        return before.lastIndexOf("<a ") > before.lastIndexOf("</a>") ? m : "";
    });
}

// Popup time in ms. The app's timeout (ms, as Quickshell's expireTimeout
// gives it: notify-send -t 3000 -> 3000) when it gives one; otherwise the
// default per urgency. Critical stays until dismissed (0).
// A timeout of 0 ("never") gets the default too: the notification stays in
// the notification center after its popup hides.
// urgency: 0 low, 1 normal, 2 critical.
function popupTimeout(expireMs, urgency, defaults) {
    if (urgency === 2)
        return 0;
    if (expireMs > 0)
        return Math.round(expireMs);
    return urgency === 0 ? defaults.low : defaults.normal;
}

// The "default" action runs on a click on the notification; the others
// are buttons.
function defaultAction(actions) {
    return actions.find(a => a.identifier === "default") ?? null;
}

function buttonActions(actions) {
    return actions.filter(a => a.identifier !== "default");
}

// The niri window of the app that sent a notification: its id, or -1.
// n: { desktopEntry, appIcon, appName } (a snapshot); windows: niri's
// window objects. The app is looked up by, in order: the desktop-entry
// hint, the app icon when it is a name (Telegram: "org.telegram.desktop";
// also in an image://icon/ URL, as archived entries keep it), the app
// name. Each is compared with the window's app_id, ignoring case; the hint
// also without a ".desktop" suffix (the app_id itself may end in
// ".desktop": org.telegram.desktop). The first one with a window wins. Of
// several windows: the focused one, else the one focused last, else the
// lowest id.
function appWindow(n, windows) {
    const key = s => (s ?? "").toLowerCase();
    const entry = key(n.desktopEntry);
    const icon = n.appIcon ?? "";
    const iconName = icon.startsWith("image://icon/") ? icon.slice(13).split("?")[0] : icon.includes("/") ? "" : icon;
    for (const want of [entry, entry.replace(/\.desktop$/, ""), key(iconName), key(n.appName)]) {
        if (!want)
            continue;
        const matches = windows.filter(w => key(w.app_id) === want);
        if (matches.length > 0)
            return matches.sort(byRecentFocus)[0].id;
    }
    return -1;
}

// niri's focus_timestamp ({ secs, nanos }, monotonic) as one number; -1 if
// the window has none.
function focusTime(w) {
    const t = w.focus_timestamp;
    return t ? t.secs * 1e9 + t.nanos : -1;
}

function byRecentFocus(a, b) {
    return (b.is_focused === true) - (a.is_focused === true) || focusTime(b) - focusTime(a) || a.id - b.id;
}

// URL for an image or icon given as a path or URL; "" for icon names
// (those go through Quickshell.iconPath) and empty strings.
function iconUrl(value) {
    if (value.startsWith("/"))
        return "file://" + value;
    if (value.includes("://"))
        return value;
    return "";
}

// Age of a notification, as macOS shows it: "now", "2m ago", "3h ago", "2d ago".
function relativeTime(timeMs, nowMs) {
    const minutes = Math.floor((nowMs - timeMs) / 60000);
    if (minutes < 1)
        return "now";
    if (minutes < 60)
        return minutes + "m ago";
    const hours = Math.floor(minutes / 60);
    if (hours < 24)
        return hours + "h ago";
    return Math.floor(hours / 24) + "d ago";
}

// Notification center groups. items: [{ app, time, ... }]. Returns
// [{ app, latest, items }] with the newest group first and the newest item
// first inside each group.
function groupByApp(items) {
    const byApp = new Map();
    for (const item of items) {
        if (!byApp.has(item.app))
            byApp.set(item.app, []);
        byApp.get(item.app).push(item);
    }
    const groups = [];
    for (const [app, list] of byApp) {
        list.sort((a, b) => b.time - a.time);
        groups.push({ app: app, latest: list[0].time, items: list });
    }
    return groups.sort((a, b) => b.latest - a.latest);
}

// Plain copy of what a card shows. The Notification object can be
// destroyed (dismissed, closed by the app) while its card is still on
// screen or sliding out; bindings to the snapshot never see null.
// Actions keep their live object (`action`) for invoking.
function snapshot(n) {
    if (!n)
        return { summary: "", body: "", appName: "", appIcon: "", desktopEntry: "", image: "", urgency: 1, expireTimeout: -1, hasInlineReply: false, inlineReplyPlaceholder: "", actions: [] };
    const actions = [];
    for (let i = 0; i < n.actions.length; i++)
        actions.push({ identifier: n.actions[i].identifier, text: n.actions[i].text, action: n.actions[i] });
    return {
        summary: n.summary,
        body: n.body,
        appName: n.appName,
        appIcon: n.appIcon,
        desktopEntry: n.desktopEntry,
        image: n.image,
        urgency: n.urgency,
        expireTimeout: n.expireTimeout,
        hasInlineReply: n.hasInlineReply,
        inlineReplyPlaceholder: n.inlineReplyPlaceholder,
        actions: actions
    };
}

// Where a swiped card goes when the gesture ends: 1 off to the right,
// -1 off to the left, 0 back in place. It leaves once moved at least
// `fraction` of its width.
function swipeOutcome(offset, width, fraction) {
    if (width <= 0 || Math.abs(offset) < width * fraction)
        return 0;
    return offset > 0 ? 1 : -1;
}

// Horizontal wheel movement in pixels. Touchpads send pixel deltas; a
// mouse tilt wheel only angle deltas (120 per notch, taken as 15 px).
function swipeDelta(pixelX, angleX) {
    return pixelX !== 0 ? pixelX : angleX / 8;
}
