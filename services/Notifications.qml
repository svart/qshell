// Notification daemon (org.freedesktop.Notifications).
//
// Every notification is tracked until it is dismissed, expired by its app,
// or closed by the app; the notification center lists them. Popups are
// separate: when a popup times out, the notification stays. While the
// center is open or Do Not Disturb is on, new notifications get no popup
// (critical ones still do under Do Not Disturb).
//
// History: the center's list and Do Not Disturb are saved to
// $XDG_STATE_HOME/qshell/notifications.json (folder mode 700) and come
// back after a restart as read-only entries ("archived": no actions, no
// reply; the app that sent them may be gone).
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Notifications
import qs
import "../lib/notify.js" as Notify
import "../lib/history.js" as HistoryLib

Singleton {
    id: root

    // Popups, newest first, as { nid }. A ListModel changes item by item, so
    // the other cards (and their timers) survive; a JS array model would
    // rebuild every card on each change.
    readonly property ListModel popups: ListModel {}
    // Popup notifications by id (ListModel cannot hold objects).
    property var byId: ({})
    // Arrival time per notification id, ms.
    property var times: ({})
    // All tracked notifications (ObjectModel).
    readonly property var tracked: server.trackedNotifications
    // Restored history entries (read-only), see lib/history.js.
    property var archived: []
    // Center groups: [{ app, latest, items: [{ n, entry, key, app, time }] }];
    // n is a live notification, entry an archived one.
    readonly property var groups: Notify.groupByApp(tracked.values.map(n => ({
                    n: n,
                    entry: null,
                    key: "n" + n.id,
                    app: n.appName,
                    time: times[n.id] ?? 0
                })).concat(archived.map(e => ({
                    n: null,
                    entry: e,
                    key: e.key,
                    app: e.appName,
                    time: e.time
                }))))

    property bool centerOpen: false
    property bool dnd: false
    // Keys ("n<id>" live, "a<i>" archived) not seen in the center yet.
    property var unreadIds: ({})
    readonly property int unread: Object.keys(unreadIds).length

    readonly property string historyDir: (Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state") + "/qshell"
    readonly property int historyLimit: 200
    // Nothing is saved before the file was read (or found missing), so a
    // start never overwrites the history with an empty list.
    property bool historyLoaded: false
    property bool historyDirReady: false

    // App icon for a notification: its icon, else its desktop entry's, else
    // a desktop entry found by app name; "" when none.
    function iconFor(notification) {
        if (!notification)
            return "";
        const name = notification.appIcon || (DesktopEntries.byId(notification.desktopEntry)?.icon ?? "") || (DesktopEntries.heuristicLookup(notification.appName)?.icon ?? "");
        return Notify.iconUrl(name) || (name !== "" ? Quickshell.iconPath(name, true) : "");
    }

    function popupIndex(id) {
        for (let i = 0; i < popups.count; i++) {
            if (popups.get(i).nid === id)
                return i;
        }
        return -1;
    }

    function showPopup(notification) {
        byId[notification.id] = notification;
        const index = popupIndex(notification.id);
        if (index > 0)
            popups.move(index, 0, 1);
        else if (index < 0)
            popups.insert(0, {
                nid: notification.id
            });
        // Older popups beyond the limit hide; their notifications stay tracked.
        while (popups.count > Theme.notificationMaxPopups)
            removePopup(popups.get(popups.count - 1).nid);
    }

    function removePopup(id) {
        const index = popupIndex(id);
        if (index >= 0)
            popups.remove(index);
        delete byId[id];
    }

    // The popup timed out or was hidden; the notification stays tracked.
    function hidePopup(id) {
        const notification = byId[id];
        removePopup(id);
        // Transient notifications are not kept once seen.
        if (notification && notification.tracked && notification.transient)
            notification.expire();
    }

    function dismiss(notification) {
        notification.dismiss();
    }

    // Runs an action; a non-resident notification is done after that.
    function invoke(notification, action) {
        const resident = notification.resident;
        action.invoke();
        if (!resident && notification.tracked)
            notification.dismiss();
    }

    // A click on a card: focuses the app's window (windowId >= 0; on niri
    // an app cannot raise its own window without an activation token, and
    // Quickshell sends none), runs the default action (if any) and closes
    // the center. A live notification is done after that unless resident.
    // notification is null for an archived entry.
    function activate(notification, action, windowId) {
        if (windowId >= 0)
            Niri.focusWindow(windowId);
        closeCenter();
        if (!notification)
            return;
        if (action)
            invoke(notification, action);
        else if (!notification.resident && notification.tracked)
            notification.dismiss();
    }

    function clearAll() {
        for (const n of tracked.values.slice())
            n.dismiss();
        archived = [];
        unreadIds = {};
    }

    function clearApp(app) {
        for (const n of tracked.values.slice()) {
            if (n.appName === app)
                n.dismiss();
        }
        for (const e of archived) {
            if (e.appName === app)
                markUnread(e.key, false);
        }
        archived = archived.filter(e => e.appName !== app);
    }

    function removeArchived(key) {
        archived = archived.filter(e => e.key !== key);
        markUnread(key, false);
    }

    function markUnread(key, on) {
        const ids = Object.assign({}, unreadIds);
        if (on)
            ids[key] = true;
        else
            delete ids[key];
        unreadIds = ids;
    }

    function saveHistory() {
        if (!historyLoaded || !historyDirReady)
            return;
        const live = tracked.values.filter(n => !n.transient).map(n => HistoryLib.toEntry("n" + n.id, Notify.snapshot(n), iconFor(n), times[n.id] ?? Date.now(), unreadIds["n" + n.id] === true));
        const old = archived.map(e => Object.assign({}, e, {
                    unread: unreadIds[e.key] === true
                }));
        historyFile.setText(HistoryLib.serialize(live.concat(old), dnd, historyLimit));
    }

    function loadHistory(text) {
        const saved = HistoryLib.parse(text);
        const restored = HistoryLib.restore(saved.entries);
        const ids = Object.assign({}, unreadIds);
        for (const e of restored) {
            if (e.unread)
                ids[e.key] = true;
        }
        unreadIds = ids;
        archived = restored;
        dnd = saved.dnd;
        adoptReloaded();
    }

    // Notifications kept over a hot reload (lastGeneration) are also in the
    // history file; they arrive after it was read. Drop their archived
    // copies and give them back their arrival time.
    function adoptReloaded() {
        const kept = tracked.values.filter(n => n.lastGeneration).map(n => ({
                    key: "n" + n.id,
                    summary: n.summary
                }));
        if (kept.length === 0 || archived.length === 0)
            return;
        const r = HistoryLib.adopt(archived, kept);
        for (const key in r.times)
            times[key.slice(1)] = r.times[key];
        for (const e of archived) {
            if (r.archived.includes(e))
                continue;
            // The live notification takes over the copy's unread state.
            if (unreadIds[e.key] === true)
                markUnread(e.origKey, true);
            markUnread(e.key, false);
        }
        archived = r.archived;
    }

    Connections {
        target: root.tracked

        function onValuesChanged() {
            root.adoptReloaded();
        }
    }

    onGroupsChanged: saveTimer.restart()
    onDndChanged: saveTimer.restart()
    onUnreadIdsChanged: saveTimer.restart()

    Timer {
        id: saveTimer
        interval: 500
        onTriggered: root.saveHistory()
    }

    Process {
        command: ["install", "-d", "-m", "700", root.historyDir]
        running: true
        onExited: code => {
            root.historyDirReady = code === 0;
            if (code !== 0)
                console.warn("notifications: cannot create", root.historyDir, "- history is not saved");
        }
    }

    FileView {
        id: historyFile

        path: root.historyDir + "/notifications.json"
        atomicWrites: true
        printErrors: false
        onLoaded: {
            // Only the first read: later "loaded" signals follow our own writes.
            if (root.historyLoaded)
                return;
            root.loadHistory(text());
            root.historyLoaded = true;
        }
        onLoadFailed: root.historyLoaded = true
        onSaveFailed: error => console.warn("notifications: cannot save history:", FileViewError.toString(error))
    }

    function openCenter() {
        centerOpen = true;
        unreadIds = {};
        // One by one (not clear() + a new byId): cards still sliding out
        // keep resolving their notification.
        while (popups.count > 0)
            removePopup(popups.get(0).nid);
    }

    function closeCenter() {
        centerOpen = false;
    }

    NotificationServer {
        id: server

        keepOnReload: true
        persistenceSupported: true
        actionsSupported: true
        bodyMarkupSupported: true
        bodyHyperlinksSupported: true
        // lib/notify.js sanitizeBody drops <img>: no remote fetches.
        bodyImagesSupported: false
        imageSupported: true
        inlineReplySupported: true

        onNotification: notification => {
            const id = notification.id;
            // Before tracking: the center's grouping reads the time.
            root.times[id] = Date.now();
            notification.tracked = true;
            notification.closed.connect(() => {
                root.removePopup(id);
                root.markUnread("n" + id, false);
            });
            if (root.centerOpen)
                return;
            root.markUnread("n" + id, true);
            if (!root.dnd || notification.urgency === NotificationUrgency.Critical)
                root.showPopup(notification);
        }
    }

    IpcHandler {
        target: "notifications"

        function toggle(): void {
            if (root.centerOpen)
                root.closeCenter();
            else
                root.openCenter();
        }

        function open(): void {
            root.openCenter();
        }

        function close(): void {
            root.closeCenter();
        }

        function clear(): void {
            root.clearAll();
        }

        function toggleDnd(): void {
            root.dnd = !root.dnd;
        }
    }
}
