// Optional features. QSHELL_NOTIFICATIONS=0 turns the notification daemon
// off: `make run` does that, so a development instance does not compete
// with the installed service for org.freedesktop.Notifications or write
// the same history file.
pragma Singleton
import Quickshell

Singleton {
    // Notification daemon, popups, center and bar button.
    readonly property bool notifications: Quickshell.env("QSHELL_NOTIFICATIONS") !== "0"
}
