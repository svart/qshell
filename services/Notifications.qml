// Notification daemon (org.freedesktop.Notifications).
//
// Every notification is tracked until it is dismissed, expired by its app,
// or closed by the app; the notification center lists them. Popups are
// separate: when a popup times out, the notification stays. While the
// center is open or Do Not Disturb is on, new notifications get no popup
// (critical ones still do under Do Not Disturb).
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Notifications
import qs
import "../lib/notify.js" as Notify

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
    // Center groups: [{ app, latest, items: [{ n, app, time }] }].
    readonly property var groups: Notify.groupByApp(tracked.values.map(n => ({
                    n: n,
                    app: n.appName,
                    time: times[n.id] ?? 0
                })))

    property bool centerOpen: false
    property bool dnd: false
    // Ids that arrived since the center was last opened.
    property var unreadIds: ({})
    readonly property int unread: Object.keys(unreadIds).length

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

    function clearAll() {
        for (const n of tracked.values.slice())
            n.dismiss();
    }

    function clearApp(app) {
        for (const n of tracked.values.slice()) {
            if (n.appName === app)
                n.dismiss();
        }
    }

    function markUnread(id, on) {
        const ids = Object.assign({}, unreadIds);
        if (on)
            ids[id] = true;
        else
            delete ids[id];
        unreadIds = ids;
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
                root.markUnread(id, false);
            });
            if (root.centerOpen)
                return;
            root.markUnread(id, true);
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
