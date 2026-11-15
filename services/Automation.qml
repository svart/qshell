// Desktop automation (deskctl) for the bar, every second: the stop file
// $XDG_RUNTIME_DIR/deskctl/stop (exists: deskctl refuses input on this
// session) and session.last (Unix ms of deskctl's last command on the
// session). Nested niri desktops are session windows with app_id "niri"
// (Niri's event stream).
pragma ComponentBehavior: Bound
pragma Singleton
import QtQml.Models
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

    readonly property var desktops: AutomationLib.desktops(Niri.state.windows)
    property bool inspect: false
    property var descriptions: ({})
    signal refreshDescriptions()

    function closeDesktop(entry) {
        if (AutomationLib.canClose(Niri.state.windows, entry))
            Niri.action(["close-window", "--id", String(entry.id)]);
    }

    // Query only while the dropdown is open. A socket belongs to the host
    // window's PID; never fall back to the host compositor on failure.
    Instantiator {
        model: root.inspect ? root.desktops : []
        delegate: Process {
            id: query
            required property var modelData
            command: ["sh", "-c", 'for s in "$XDG_RUNTIME_DIR"/niri.*."$1".sock; do [ -S "$s" ] || continue; export NIRI_SOCKET="$s"; exec timeout 1s niri msg -j windows; done', "sh", String(modelData.pid)]
            running: true
            property Connections poll: Connections {
                target: root
                function onRefreshDescriptions() { query.running = true; }
            }
            stdout: StdioCollector {
                onStreamFinished: {
                    let summary = "No app description available";
                    try {
                        summary = AutomationLib.description(JSON.parse(text));
                    } catch (_) {}
                    const next = Object.assign({}, root.descriptions);
                    next[query.modelData.pid] = summary;
                    root.descriptions = next;
                }
            }
        }
    }

    Timer {
        interval: 3000
        running: root.inspect
        repeat: true
        onTriggered: root.refreshDescriptions()
    }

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
