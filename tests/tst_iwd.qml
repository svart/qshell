import QtQuick
import QtTest
import "../lib/iwd.js" as Iwd

TestCase {
    name: "Iwd"

    // Shape of `busctl --json=short` output from iwd (names made up).
    readonly property string objects: JSON.stringify({
        type: "a{oa{sa{sv}}}",
        data: [{
            "/net/connman/iwd/0/3": {
                "net.connman.iwd.Device": { Name: { type: "s", data: "wlan0" }, Powered: { type: "b", data: true } },
                "net.connman.iwd.Station": { State: { type: "s", data: "connected" }, Scanning: { type: "b", data: false }, ConnectedNetwork: { type: "o", data: "/net/connman/iwd/0/3/aa_open" } }
            },
            "/net/connman/iwd/0/3/aa_open": { "net.connman.iwd.Network": { Name: { type: "s", data: "Cafe Guest" }, Type: { type: "s", data: "open" }, Connected: { type: "b", data: true }, KnownNetwork: { type: "o", data: "/net/connman/iwd/aa_open" } } },
            "/net/connman/iwd/0/3/bb_psk": { "net.connman.iwd.Network": { Name: { type: "s", data: "Home 5G" }, Type: { type: "s", data: "psk" }, Connected: { type: "b", data: false }, KnownNetwork: { type: "o", data: "/net/connman/iwd/bb_psk" } } },
            "/net/connman/iwd/0/3/cc_psk": { "net.connman.iwd.Network": { Name: { type: "s", data: "Neighbour's very long network name..." }, Type: { type: "s", data: "psk" }, Connected: { type: "b", data: false } } },
            "/net/connman/iwd/0/3/dd_8021x": { "net.connman.iwd.Network": { Name: { type: "s", data: "Corp" }, Type: { type: "s", data: "8021x" }, Connected: { type: "b", data: false } } }
        }]
    })
    readonly property string ordered: JSON.stringify({ type: "a(on)", data: [[["/net/connman/iwd/0/3/bb_psk", -4500], ["/net/connman/iwd/0/3/aa_open", -5900], ["/net/connman/iwd/0/3/cc_psk", -8000], ["/net/connman/iwd/0/3/dd_8021x", -9500]]] })

    function test_parseObjects() {
        const o = Iwd.parseObjects(objects);
        compare(o.device.name, "wlan0");
        verify(o.device.powered);
        compare(o.station.state, "connected");
        compare(o.station.connected, "/net/connman/iwd/0/3/aa_open");
        compare(Object.keys(o.networks).length, 4);
        verify(o.networks["/net/connman/iwd/0/3/bb_psk"].known);
        verify(!o.networks["/net/connman/iwd/0/3/cc_psk"].known);
    }

    function test_parseObjects_garbage() {
        const o = Iwd.parseObjects("not json");
        compare(o.device, null);
        compare(Object.keys(o.networks).length, 0);
    }

    function test_networks() {
        const list = Iwd.networks(Iwd.parseObjects(objects), ordered);
        compare(list.map(n => n.name), ["Cafe Guest", "Home 5G", "Neighbour's very long network name...", "Corp"], "connected first, then iwd's order");
        compare(list[1].signal, 100, "-45 dBm");
        compare(list[0].signal, 68, "-59 dBm (waybar formula)");
        compare(list[3].signal, 0, "-95 dBm");
        verify(list[1].secured && !list[0].secured);
    }

    function test_connectable() {
        const list = Iwd.networks(Iwd.parseObjects(objects), ordered);
        verify(Iwd.connectable(list[0]), "open");
        verify(Iwd.connectable(list[1]), "known psk");
        verify(!Iwd.connectable(list[2]), "unknown psk: iwgtk");
        verify(!Iwd.connectable(list[3]), "8021x: iwgtk");
    }
}
