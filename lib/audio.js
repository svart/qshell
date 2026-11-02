// Output devices: port names and the sink list for the control center's
// output picker (port rules from waybar 0.15.0 pulseaudio.cpp).
.pragma library

// waybar's port keys, in its order; the first one found in the text wins.
const PORT_KEYS = ["headphone", "speaker", "hdmi", "headset", "hands-free", "portable", "car", "hifi", "phone"];

// waybar matches keys against "<active port name><form factor>". With UCM
// (this laptop) every port is its own sink, so the sink name carries the
// port ("...HiFi__Headphones__sink"); pass name + form factor.
function portKey(text) {
    const lower = text.toLowerCase();
    for (const key of PORT_KEYS) {
        if (lower.includes(key))
            return key;
    }
    return "";
}

// waybar AudioBackend::isBluetooth checks the sink's monitor name the same way.
function isBluetooth(sinkName) {
    return sinkName.includes("bluez") || sinkName.includes("a2dp_sink") || sinkName.includes("a2dp-sink");
}

// Output devices from `pactl -f json list sinks`, without the ones whose
// only port is "not available" (unplugged HDMI):
// [{ name, label, isDefault }]. Label: the active port's description for
// built-in cards ("Speaker", "HDMI / DisplayPort 1 Output"), the device's
// own description for Bluetooth.
function parseSinks(text, defaultName) {
    let sinks;
    try {
        sinks = JSON.parse(text);
    } catch (e) {
        return [];
    }
    const out = [];
    for (const s of sinks) {
        const ports = s.ports || [];
        const active = ports.find(p => p.name === s.active_port);
        if (ports.length > 0 && ports.every(p => p.availability === "not available"))
            continue;
        const label = isBluetooth(s.name) || !active ? s.description : active.description;
        out.push({ name: s.name, label: label, isDefault: s.name === defaultName });
    }
    return out;
}

