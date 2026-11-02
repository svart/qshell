import QtQuick
import QtTest
import "../lib/bluetooth.js" as Bt

TestCase {
    name: "Bluetooth"

    // state: BluetoothDeviceState order: 0 Disconnected, 1 Connected,
    // 2 Disconnecting, 3 Connecting.
    function dev(name, state, extra) {
        return Object.assign({ name: name, state: state, batteryAvailable: false, battery: 0 }, extra || {});
    }

    function test_sortDevices() {
        const sorted = Bt.sortDevices([dev("Bose", 0), dev("JBL", 1), dev("Apple", 0), dev("Mouse", 3)]);
        compare(sorted.map(d => d.name), ["JBL", "Mouse", "Apple", "Bose"], "connected, then connecting, then by name");
    }

    function test_status_data() {
        return [
            { tag: "connected with battery", d: dev("x", 1, { batteryAvailable: true, battery: 0.8 }), expected: "Connected · 80%" },
            { tag: "connected", d: dev("x", 1), expected: "Connected" },
            { tag: "connecting", d: dev("x", 3), expected: "Connecting…" },
            { tag: "disconnecting", d: dev("x", 2), expected: "Disconnecting…" },
            { tag: "not connected", d: dev("x", 0), expected: "Not connected" },
        ];
    }

    function test_status(data) {
        compare(Bt.status(data.d), data.expected);
    }

    function test_barState() {
        compare(Bt.barState(false, []), "off");
        compare(Bt.barState(true, [dev("a", 0)]), "on");
        compare(Bt.barState(true, [dev("a", 0), dev("b", 1)]), "connected");
    }

    function test_nearby() {
        const list = [
            dev("JBL", 0, { paired: true }),
            dev("Speaker", 0, { paired: false }),
            dev("", 0, { paired: false }),
            dev("AA-BB-CC-DD-EE-FF", 0, { paired: false, address: "AA:BB:CC:DD:EE:FF" }),
        ];
        compare(Bt.nearby(list).map(d => d.name), ["Speaker"], "unpaired, with a real name");
    }
}
