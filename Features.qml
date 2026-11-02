// Features still in development. Off in the installed service, which loads
// from this repo; `make run-notifications` turns notifications on.
pragma Singleton
import Quickshell

Singleton {
    // Notification daemon, popups, center and bar button (until the mako
    // cutover, Task 15).
    readonly property bool notifications: Quickshell.env("QSHELL_NOTIFICATIONS") === "1"
}
