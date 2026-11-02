// Optional features. `make run` turns notifications, the polkit agent and
// the on-screen display off, so a development instance does not compete
// with the installed service for org.freedesktop.Notifications, the polkit
// agent slot or the notification history file, nor show a second OSD.
pragma Singleton
import Quickshell

Singleton {
    // Notification daemon, popups, center and bar button.
    readonly property bool notifications: Quickshell.env("QSHELL_NOTIFICATIONS") !== "0"
    // Polkit authentication agent (one per session).
    readonly property bool polkit: Quickshell.env("QSHELL_POLKIT") !== "0"
    // Bluetooth bar icon and popup (hides blueman's tray icon; blueman stays
    // the pairing agent).
    readonly property bool bluetooth: Quickshell.env("QSHELL_BLUETOOTH") !== "0"
    // Wallpaper (replaces swaybg).
    readonly property bool wallpaper: Quickshell.env("QSHELL_WALLPAPER") !== "0"
    // Blurred wallpaper in niri's overview backdrop. Needs the niri
    // layer-rule (place-within-backdrop) for "qshell-backdrop", in the dots
    // niri config; without it the blurred copy would cover the wallpaper.
    readonly property bool wallpaperBackdrop: wallpaper && Quickshell.env("QSHELL_WALLPAPER_BACKDROP") !== "0"
    // v3 bar redesign: in development, only with QSHELL_NEWBAR=1 until the
    // cutover (Task 24); the old bar runs otherwise.
    readonly property bool newBar: Quickshell.env("QSHELL_NEWBAR") === "1"
    // Volume/brightness/microphone on-screen display.
    readonly property bool osd: Quickshell.env("QSHELL_OSD") !== "0"
}
