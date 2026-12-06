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
    // Bluetooth in the status button and control center (hides blueman's
    // tray icon; blueman stays the pairing agent).
    readonly property bool bluetooth: Quickshell.env("QSHELL_BLUETOOTH") !== "0"
    // Wallpaper (replaces swaybg).
    readonly property bool wallpaper: Quickshell.env("QSHELL_WALLPAPER") !== "0"
    // Blurred wallpaper in niri's overview backdrop. Needs the niri
    // layer-rule (place-within-backdrop) for "qshell-backdrop", in the dots
    // niri config; without it the blurred copy would cover the wallpaper.
    readonly property bool wallpaperBackdrop: wallpaper && Quickshell.env("QSHELL_WALLPAPER_BACKDROP") !== "0"
    // Lock and idle setup files (swaylock config; swayidle config and
    // restart). Off in the dev instance: it must not change the real setup.
    readonly property bool idle: Quickshell.env("QSHELL_IDLE") !== "0"
    // Volume/brightness/microphone on-screen display.
    readonly property bool osd: Quickshell.env("QSHELL_OSD") !== "0"
    // niri theme file ($XDG_CONFIG_HOME/qshell/niri.kdl) for the
    // recent-windows switcher. Off in the dev instance: it must not change
    // the real niri look.
    readonly property bool niriTheme: Quickshell.env("QSHELL_NIRI_THEME") !== "0"
    // Window placement issues niri actions and owns its placement history.
    readonly property bool windowPlacement: Quickshell.env("QSHELL_WINDOW_PLACEMENT") !== "0"
    // The Settings page can start the monitor service. Keep it off in make run.
    readonly property bool monitors: Quickshell.env("QSHELL_MONITORS") !== "0"
    // Launcher (IPC `launcher`); owns the usage file launcher.json.
    readonly property bool launcher: Quickshell.env("QSHELL_LAUNCHER") !== "0"
}
