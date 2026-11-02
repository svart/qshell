// Bluetooth popup helpers. Device state numbers follow
// BluetoothDeviceState: 0 Disconnected, 1 Connected, 2 Disconnecting,
// 3 Connecting.
.pragma library

const CONNECTED = 1;
const DISCONNECTING = 2;
const CONNECTING = 3;

function rank(d) {
    return d.state === CONNECTED ? 0 : d.state === CONNECTING || d.state === DISCONNECTING ? 1 : 2;
}

// Connected first, then the ones changing, then by name.
function sortDevices(devices) {
    return devices.slice().sort((a, b) => rank(a) - rank(b) || a.name.localeCompare(b.name));
}

// "Connected · 80%", "Connecting…", "Not connected".
function status(d) {
    if (d.state === CONNECTED)
        return d.batteryAvailable ? "Connected · " + Math.round(d.battery * 100) + "%" : "Connected";
    if (d.state === CONNECTING)
        return "Connecting…";
    if (d.state === DISCONNECTING)
        return "Disconnecting…";
    return "Not connected";
}

// Bar icon state: "off", "on" or "connected".
function barState(enabled, devices) {
    if (!enabled)
        return "off";
    return devices.some(d => d.state === CONNECTED) ? "connected" : "on";
}

// Discovered devices worth listing: not paired, with a real name (BlueZ
// uses the address as the name of devices that did not send one).
function nearby(devices) {
    return devices.filter(d => !d.paired && d.name !== "" && d.name.replace(/[-:]/g, "") !== (d.address ?? "").replace(/[-:]/g, ""));
}
