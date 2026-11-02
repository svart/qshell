// Network state for the default-route interface, as waybar's network module.
// Route, wireless signal and byte counters come from /proc; the SSID from
// `iw dev <if> link` (iwd: no NetworkManager for Quickshell.Networking).
// Changes show at once via `ip monitor`; rates are averaged over 20 s.
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "../lib/net.js" as NetLib

Singleton {
    id: root

    property string iface: ""
    property bool wireless: false
    property int signalDbm: 0
    property string essid: ""
    // bits per second over the last interval
    property real upBits: 0
    property real downBits: 0
    property var lastBytes: null
    // The first route -> wireless -> SSID read has finished. Before that the
    // state would flicker (disconnected, eth, wifi) as each step loads.
    property bool ready: false

    readonly property string state: NetLib.state(iface, wireless, essid)
    readonly property int signalStrength: NetLib.signalPercent(signalDbm)

    // Re-read route -> wireless -> SSID (each step starts the next).
    function refresh() {
        route.reload();
    }

    FileView {
        id: route
        path: "/proc/net/route"
        onLoaded: {
            const iface = NetLib.defaultRouteIface(text());
            if (iface !== root.iface) {
                root.iface = iface;
                root.lastBytes = null;
            }
            wirelessFile.reload();
        }
    }

    FileView {
        id: wirelessFile
        path: "/proc/net/wireless"
        onLoaded: {
            const dbm = NetLib.wirelessSignal(text(), root.iface);
            root.wireless = dbm !== null;
            root.signalDbm = dbm ?? 0;
            if (root.wireless) {
                iw.exec(["iw", "dev", root.iface, "link"]);
            } else {
                root.essid = "";
                root.ready = true;
            }
        }
    }

    Process {
        id: iw
        stdout: StdioCollector {
            onStreamFinished: {
                root.essid = NetLib.parseIwLink(text);
                root.ready = true;
            }
        }
    }

    FileView {
        id: dev
        path: "/proc/net/dev"
        onLoaded: {
            const bytes = NetLib.netDevBytes(text(), root.iface);
            const now = Date.now();
            if (bytes && root.lastBytes) {
                const seconds = (now - root.lastBytes.time) / 1000;
                if (seconds > 0) {
                    root.downBits = Math.max(0, bytes.rx - root.lastBytes.rx) * 8 / seconds;
                    root.upBits = Math.max(0, bytes.tx - root.lastBytes.tx) * 8 / seconds;
                }
            } else {
                root.downBits = 0;
                root.upBits = 0;
            }
            root.lastBytes = bytes ? Object.assign({ time: now }, bytes) : null;
        }
    }

    // waybar "interval": 20 for the rates; also refreshes signal strength.
    Timer {
        interval: 20000
        running: true
        repeat: true
        onTriggered: {
            root.refresh();
            dev.reload();
        }
    }

    // Route and link changes (connect, disconnect, roaming) show at once,
    // like waybar's netlink listener. Bursts of events are merged.
    Process {
        id: monitor
        command: ["ip", "monitor", "route", "link"]
        running: true
        stdout: SplitParser {
            onRead: settle.restart()
        }
        onExited: restartMonitor.start()
    }

    Timer {
        id: settle
        interval: 300
        onTriggered: root.refresh()
    }

    Timer {
        id: restartMonitor
        interval: 1000
        onTriggered: {
            root.refresh();
            monitor.running = true;
        }
    }
}
