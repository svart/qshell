// Optional features. `make run` turns notifications and the polkit agent
// off, so a development instance does not compete with the installed
// service for org.freedesktop.Notifications, the polkit agent slot, or the
// notification history file.
pragma Singleton
import Quickshell

Singleton {
    // Notification daemon, popups, center and bar button.
    readonly property bool notifications: Quickshell.env("QSHELL_NOTIFICATIONS") !== "0"
    // Polkit authentication agent (one per session).
    readonly property bool polkit: Quickshell.env("QSHELL_POLKIT") !== "0"
}
