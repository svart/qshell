// Network state for the default-route interface, as waybar's network module.
// Route and wireless signal come from /proc; the SSID from
// `iw dev <if> link` (iwd: no NetworkManager for Quickshell.Networking).
// Changes show at once via `ip monitor`.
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
            root.iface = iface;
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

    // Signal strength has no change events: re-read every 20 s (as waybar).
    Timer {
        interval: 20000
        running: true
        repeat: true
        onTriggered: root.refresh()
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
