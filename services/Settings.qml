// Settings window state: open or not, and the page shown. The window
// (modules/SettingsWindow.qml) shows it; the control center's gear, the
// launcher's Commands and IPC open it.
//   qs -c qshell ipc call settings open|close|toggle
//   qs -c qshell ipc call settings page wallpaper
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs

Singleton {
    id: root

    property bool open: false
    property string page: "idle"
    // Page keys in order (labels and icons: modules/SettingsWindow.qml).
    readonly property var pages: ["idle", "clock", "thresholds", "appearance", "battery", "system-monitor", "widgets", "window-placement"].concat(Features.wallpaper ? ["wallpaper"] : [], Features.monitors ? ["monitors"] : [])

    // Opens the window on `key`; an unknown page opens it where it was.
    function openPage(key) {
        if (pages.includes(key))
            page = key;
        open = true;
    }

    IpcHandler {
        target: "settings"

        function open(): void {
            root.open = true;
        }

        function close(): void {
            root.open = false;
        }

        function toggle(): void {
            root.open = !root.open;
        }

        // Page keys are listed in pages above.
        function page(key: string): void {
            root.openPage(key);
        }
    }
}
