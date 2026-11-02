// Volume label like waybar's pulseaudio module (waybar 0.15.0 pulseaudio.cpp).
.pragma library
.import "format.js" as Format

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

// state: { volume (0-100), muted, bluetooth, port }
// formats: { format, bluetooth, muted, icons: { <port key>: [...], default: [...] } }
// Muted wins over bluetooth (no format-bluetooth-muted, so format-muted).
function label(state, formats) {
    if (state.muted)
        return Format.render(formats.muted, { volume: state.volume });
    const icons = formats.icons[state.port] || formats.icons["default"] || [];
    const template = state.bluetooth ? formats.bluetooth : formats.format;
    return Format.render(template, { icon: Format.levelIcon(state.volume, icons), volume: state.volume });
}

// New volume (0-1) after scroll steps (waybar sign: up = -1), 1% each,
// limited to 0-100% (waybar max-volume default 100).
function stepVolume(volume, steps) {
    const percent = Math.round(volume * 100) - steps;
    return Math.max(0, Math.min(100, percent)) / 100;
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

