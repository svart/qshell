// Bluetooth through BlueZ (Quickshell.Bluetooth): adapter power, scanning,
// paired and nearby devices. Pairing confirmations (PIN, passkey) come from
// blueman's agent, which keeps running; Quickshell has no agent.
pragma Singleton
pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Bluetooth
import "../lib/bluetooth.js" as BtLib

Singleton {
    id: root

    // var: the linter cannot resolve Quickshell.Bluetooth's types here.
    // qmllint disable unresolved-type
    readonly property var adapter: Bluetooth.defaultAdapter
    // qmllint enable unresolved-type
    readonly property bool available: adapter !== null
    readonly property bool enabled: available && adapter.enabled
    readonly property bool scanning: available && adapter.discovering
    readonly property var devices: available ? adapter.devices.values : []
    readonly property var paired: BtLib.sortDevices(devices.filter(d => d.paired))
    readonly property var nearby: BtLib.sortDevices(BtLib.nearby(devices))
    readonly property var connected: devices.filter(d => d.connected)
    // "off", "on" or "connected"
    readonly property string state: BtLib.barState(enabled, devices)
    // Addresses to connect to once pairing finished.
    property var connectAfterPair: ({})

    function setEnabled(on) {
        if (available)
            adapter.enabled = on;
    }

    function setScanning(on) {
        if (enabled && adapter.discovering !== on)
            adapter.discovering = on;
    }

    function toggleDevice(device) {
        if (device.connected)
            device.disconnect();
        else if (device.state === BluetoothDeviceState.Disconnected)
            device.connect();
    }

    // Pair, trust, and connect when pairing finished.
    function pair(device) {
        connectAfterPair = Object.assign({}, connectAfterPair, {
            [device.address]: true
        });
        device.trusted = true;
        device.pair();
    }

    // A newly paired device shows up in `paired`: connect it if asked.
    Instantiator {
        model: root.paired

        delegate: QtObject {
            required property BluetoothDevice modelData

            Component.onCompleted: {
                if (!root.connectAfterPair[modelData.address])
                    return;
                const pending = Object.assign({}, root.connectAfterPair);
                delete pending[modelData.address];
                root.connectAfterPair = pending;
                if (!modelData.connected)
                    modelData.connect();
            }
        }
    }
}
