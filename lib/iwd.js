// Wi-Fi state from iwd's D-Bus interface, read with
//   busctl --system --json=short call net.connman.iwd / org.freedesktop.DBus.ObjectManager GetManagedObjects
//   busctl --system --json=short call net.connman.iwd <station> net.connman.iwd.Station GetOrderedNetworks
// (full network names, unlike iwctl's 80-column tables).
.pragma library
.import "net.js" as Net

function value(v) {
    return v !== null && typeof v === "object" && "data" in v ? v.data : v;
}

// { device: { path, name, powered }, station: { path, state, scanning,
// connected }, networks: { path: { name, type, connected, known } } }
// from GetManagedObjects JSON; device/station null without Wi-Fi.
function parseObjects(text) {
    const out = { device: null, station: null, networks: {} };
    let objects;
    try {
        objects = JSON.parse(text).data[0];
    } catch (e) {
        return out;
    }
    for (const path in objects) {
        const ifaces = objects[path];
        const dev = ifaces["net.connman.iwd.Device"];
        if (dev && out.device === null)
            out.device = { path: path, name: value(dev.Name), powered: value(dev.Powered) === true };
        const st = ifaces["net.connman.iwd.Station"];
        if (st && out.station === null)
            out.station = { path: path, state: value(st.State) ?? "", scanning: value(st.Scanning) === true, connected: value(st.ConnectedNetwork) ?? "" };
        const net = ifaces["net.connman.iwd.Network"];
        if (net)
            out.networks[path] = { name: value(net.Name), type: value(net.Type), connected: value(net.Connected) === true, known: !!value(net.KnownNetwork) };
    }
    return out;
}

// Networks in iwd's order (strongest first), the connected one first:
// [{ path, name, type, secured, connected, known, signal (0-100) }].
// GetOrderedNetworks gives signal strength in 100 * dBm.
function networks(objects, orderedText) {
    let ordered = [];
    try {
        ordered = JSON.parse(orderedText).data[0];
    } catch (e) {
        ordered = [];
    }
    const list = [];
    for (const [path, strength] of ordered) {
        const n = objects.networks[path];
        if (!n)
            continue;
        list.push({ path: path, name: n.name, type: n.type, secured: n.type !== "open", connected: n.connected, known: n.known, signal: Net.signalPercent(Math.round(strength / 100)) });
    }
    // Not sort(): QML's JS engine does not keep equal items in order.
    return list.filter(n => n.connected).concat(list.filter(n => !n.connected));
}

// iwd connects to known and open networks by itself; others need a
// passphrase or enterprise setup (iwgtk).
function connectable(network) {
    return network.known || network.type === "open";
}
