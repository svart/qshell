// Wi-Fi through iwd's D-Bus interface (busctl, JSON): radio power, nearby
// networks, scanning, connecting. Refreshes only while `watching` (the
// control center's Wi-Fi page is open); the bar's own Wi-Fi state comes
// from services/Network.qml.
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "../lib/iwd.js" as IwdLib

Singleton {
    id: root

    property var objects: IwdLib.parseObjects("")
    // [{ path, name, type, secured, connected, known, signal }]
    property var networks: []
    property bool watching: false
    readonly property bool available: objects.device !== null
    readonly property bool powered: available && objects.device.powered
    readonly property bool scanning: objects.station !== null && objects.station.scanning
    // Path of the network a connect was started for, until it connects.
    property string connecting: ""

    function busctl(args) {
        return ["busctl", "--system", "--json=short"].concat(args);
    }

    function refresh() {
        if (!objectsProc.running)
            objectsProc.exec(busctl(["call", "net.connman.iwd", "/", "org.freedesktop.DBus.ObjectManager", "GetManagedObjects"]));
    }

    function setPowered(on) {
        if (!available)
            return;
        action.exec(busctl(["set-property", "net.connman.iwd", objects.device.path, "net.connman.iwd.Device", "Powered", "b", on ? "true" : "false"]));
    }

    function scan() {
        if (objects.station !== null)
            action.exec(busctl(["call", "net.connman.iwd", objects.station.path, "net.connman.iwd.Station", "Scan"]));
    }

    // Known and open networks connect directly; others need a passphrase
    // or enterprise setup, which iwgtk handles.
    function connect(network) {
        if (network.connected)
            return;
        if (!IwdLib.connectable(network)) {
            Quickshell.execDetached(["iwgtk"]);
            return;
        }
        connecting = network.path;
        action.exec(busctl(["call", "net.connman.iwd", network.path, "net.connman.iwd.Network", "Connect"]));
    }

    onWatchingChanged: {
        if (watching) {
            refresh();
            scan();
        }
    }

    Process {
        id: objectsProc
        stdout: StdioCollector {
            onStreamFinished: {
                root.objects = IwdLib.parseObjects(text);
                if (root.objects.station !== null)
                    orderedProc.exec(root.busctl(["call", "net.connman.iwd", root.objects.station.path, "net.connman.iwd.Station", "GetOrderedNetworks"]));
                else
                    root.networks = [];
            }
        }
    }

    Process {
        id: orderedProc
        stdout: StdioCollector {
            onStreamFinished: {
                root.networks = IwdLib.networks(root.objects, text);
                if (root.networks.some(n => n.path === root.connecting && n.connected))
                    root.connecting = "";
            }
        }
    }

    // Set-property, scan and connect: refresh when done (errors such as a
    // failed connect are logged by busctl on stderr).
    Process {
        id: action
        onExited: code => {
            if (code !== 0)
                root.connecting = "";
            root.refresh();
        }
    }

    Timer {
        interval: 3000
        running: root.watching
        repeat: true
        onTriggered: root.refresh()
    }
}
