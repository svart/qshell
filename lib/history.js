// Notification history file: what the notification center showed, so it
// survives a restart or logout. Restored entries are read-only (the app
// that sent them may be gone, and so are their actions).
.pragma library

const VERSION = 1;

// Images that still resolve after a restart: files and theme icons.
// Quickshell's in-memory images (image://qsimage/...) do not.
function persistableImage(url) {
    if (url.startsWith("file://") || url.startsWith("/") || url.startsWith("image://icon/"))
        return url;
    return "";
}

// A history entry from a card snapshot (lib/notify.js snapshot).
function toEntry(key, view, appIcon, time, unread) {
    return {
        key: key,
        appName: view.appName,
        appIcon: persistableImage(appIcon),
        summary: view.summary,
        body: view.body,
        image: persistableImage(view.image),
        urgency: view.urgency,
        time: time,
        unread: unread
    };
}

function isEntry(e) {
    return e !== null && typeof e === "object" && typeof e.key === "string" && typeof e.summary === "string" && typeof e.body === "string" && typeof e.time === "number";
}

// JSON text with the newest `cap` entries.
function serialize(entries, dnd, cap) {
    const newest = entries.slice().sort((a, b) => b.time - a.time).slice(0, cap);
    return JSON.stringify({ version: VERSION, dnd: dnd, entries: newest }, null, 1);
}

// { dnd, entries } from file text; defaults for anything unreadable.
function parse(text) {
    let data = null;
    try {
        data = JSON.parse(text);
    } catch (e) {
        data = null;
    }
    if (!data || typeof data !== "object" || data.version !== VERSION || !Array.isArray(data.entries))
        return { dnd: false, entries: [] };
    return {
        dnd: data.dnd === true,
        entries: data.entries.filter(isEntry).map(e => ({
            key: e.key,
            appName: String(e.appName ?? ""),
            appIcon: persistableImage(String(e.appIcon ?? "")),
            summary: e.summary,
            body: e.body,
            image: persistableImage(String(e.image ?? "")),
            urgency: Number(e.urgency ?? 1),
            time: e.time,
            unread: e.unread === true
        }))
    };
}

// Saved entries with new keys "a0", "a1", ... (live notification ids
// restart after a real restart); origKey keeps the saved key for adopt().
function restore(saved) {
    return saved.map((e, i) => Object.assign({}, e, {
                key: "a" + i,
                origKey: e.key
            }));
}

// After a hot reload, Quickshell hands the kept notifications back to the
// new server (marked lastGeneration) a moment after the history file was
// read, so they are also in the archive. live: [{ key, summary }] of those
// kept notifications. Returns the archive without them, and their saved
// arrival times by live key.
function adopt(archived, live) {
    const times = {};
    const keep = [];
    for (const e of archived) {
        const match = live.find(l => l.key === e.origKey && l.summary === e.summary);
        if (match)
            times[match.key] = e.time;
        else
            keep.push(e);
    }
    return { archived: keep, times: times };
}
