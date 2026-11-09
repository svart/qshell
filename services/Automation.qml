// Desktop automation (deskctl) for the bar, every second: the stop file
// $XDG_RUNTIME_DIR/deskctl/stop (exists: deskctl refuses input on this
// session) and session.last (Unix ms of deskctl's last command on the
// session). Nested niri desktops are session windows with app_id "niri"
// (Niri's event stream).
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs
import "../lib/automation.js" as AutomationLib

Singleton {
    id: root

    readonly property string dir: Quickshell.env("XDG_RUNTIME_DIR") + "/deskctl"
    property bool forbidden: false
    property real lastSessionMs: 0
    property real nowMs: Date.now()
    readonly property bool sessionActive: AutomationLib.sessionActive(lastSessionMs, nowMs, Theme.automationActiveMs)
    readonly property int nested: AutomationLib.nestedCount(Niri.state.windows)
    // "forbidden", "session", "nested" or "" (show nothing).
    readonly property string state: AutomationLib.state(forbidden, sessionActive, nested)

    FileView {
        id: stopFile
        path: root.dir + "/stop"
        printErrors: false
        onLoaded: root.forbidden = true
        onLoadFailed: root.forbidden = false
    }

    FileView {
        id: markFile
        path: root.dir + "/session.last"
        printErrors: false
        onLoaded: root.lastSessionMs = AutomationLib.parseMs(text())
        onLoadFailed: root.lastSessionMs = 0
    }

    Timer {
        interval: 1000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: {
            root.nowMs = Date.now();
            stopFile.reload();
            markFile.reload();
        }
    }
}
