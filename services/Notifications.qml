// Notification daemon (org.freedesktop.Notifications).
//
// Every notification is tracked until it is dismissed, expired by its app,
// or closed by the app. Its popup is separate: when the popup times out,
// the notification stays (the notification center lists it, Task 13).
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Services.Notifications
import qs

Singleton {
    id: root

    // Popups, newest first, as { nid }. A ListModel changes item by item, so
    // the other cards (and their timers) survive; a JS array model would
    // rebuild every card on each change.
    readonly property ListModel popups: ListModel {}
    // Popup notifications by id (ListModel cannot hold objects).
    property var byId: ({})
    // Arrival (or last replacement) time per notification id, ms.
    property var times: ({})
    // All tracked notifications (ObjectModel).
    readonly property var tracked: server.trackedNotifications

    function popupIndex(id) {
        for (let i = 0; i < popups.count; i++) {
            if (popups.get(i).nid === id)
                return i;
        }
        return -1;
    }

    function showPopup(notification) {
        byId[notification.id] = notification;
        times[notification.id] = Date.now();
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

    function hidePopup(notification) {
        removePopup(notification.id);
        // Transient notifications are not kept once seen.
        if (notification.tracked && notification.transient)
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
            notification.tracked = true;
            const id = notification.id;
            notification.closed.connect(() => root.removePopup(id));
            root.showPopup(notification);
        }
    }
}
