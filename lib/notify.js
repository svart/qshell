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
