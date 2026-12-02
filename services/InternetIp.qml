// One poller for all bars. Load the native backend only for enabled checks.
pragma Singleton
import QtQuick
import Quickshell
import qs

Singleton {
    id: root

    readonly property bool enabled: Config.ready && Config.values.widgets.internetIp.enabled
    readonly property bool unavailable: backend.status === Loader.Error
    readonly property bool canRefresh: enabled && !checking && backend.status === Loader.Ready
    readonly property var nativeBackend: backend.item
    property var result: null
    readonly property string countryName: {
        // The backend returns the ISO code as two regional indicators.
        const flag = result?.flag ?? "";
        if (!/^[\uD83C][\uDDE6-\uDDFF][\uD83C][\uDDE6-\uDDFF]$/.test(flag))
            return "";
        const code = String.fromCharCode(flag.charCodeAt(1) - 0xDDE6 + 65, flag.charCodeAt(3) - 0xDDE6 + 65);
        return Time.countryNames[code] ?? code;
    }
    property bool checking: false
    property bool discardResult: false

    function refresh() {
        if (!enabled || checking || backend.status !== Loader.Ready)
            return;
        checking = true;
        nativeBackend.start();
    }

    onEnabledChanged: {
        if (enabled) {
            refresh();
        } else {
            // An already-started Rust request keeps its original timeout.
            discardResult = checking;
            result = null;
        }
    }

    Loader {
        id: backend

        active: root.enabled || root.checking
        source: "file://" + Quickshell.shellPath(".build/internet-ip/qml/Backend.qml")
        onLoaded: root.refresh()
    }

    Connections {
        target: root.nativeBackend
        function onCompleted(result) {
            root.checking = false;
            if (root.discardResult) {
                root.discardResult = false;
                root.refresh();
            } else if (root.enabled) {
                root.result = Object.assign({}, result, {
                    checkedAt: Date.now()
                });
            }
        }
    }

    Timer {
        interval: Config.values.widgets.internetIp.intervalSeconds * 1000
        running: root.enabled && backend.status === Loader.Ready
        repeat: true
        onTriggered: root.refresh()
    }
}
