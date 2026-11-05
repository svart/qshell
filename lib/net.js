// Network state from /proc files and `iw`, matching waybar's network module
// (waybar 0.15.0 network.cpp) where it reads the same facts from netlink.
.pragma library

// Interface of the main-table IPv4 default route with the lowest metric
// (ties keep the first), from /proc/net/route; "" when there is none.
function defaultRouteIface(text) {
    let best = "";
    let bestMetric = Infinity;
    for (const line of text.split("\n").slice(1)) {
        const f = line.trim().split(/\s+/);
        if (f.length < 8)
            continue;
        const [iface, dest, gateway, flags, , , metric, mask] = f;
        const hasGateway = (parseInt(flags, 16) & 0x2) !== 0 && gateway !== "00000000";
        if (dest === "00000000" && mask === "00000000" && hasGateway && Number(metric) < bestMetric) {
            best = iface;
            bestMetric = Number(metric);
        }
    }
    return best;
}

// Signal level in dBm for iface from /proc/net/wireless; null if the
// interface is not wireless.
function wirelessSignal(text, iface) {
    for (const line of text.split("\n").slice(2)) {
        const m = /^\s*([^:\s]+):\s+\S+\s+(\S+)\s+(\S+)/.exec(line);
        if (m && m[1] === iface)
            return Math.trunc(parseFloat(m[3]));
    }
    return null;
}

// waybar: 100 - |dBm - (-45)| / (-45 - -90) * 100, truncated, 0..100.
function signalPercent(dbm) {
    const strength = Math.trunc(100 - Math.abs(dbm + 45) / 45 * 100);
    return Math.max(0, Math.min(100, strength));
}

// SSID from `iw dev <iface> link`; "" when not connected.
function parseIwLink(text) {
    const m = /^\s*SSID:\s*(.*)$/m.exec(text);
    return m ? m[1] : "";
}

// waybar getNetworkState: no default route = disconnected; an SSID = wifi;
// otherwise ethernet.
function state(iface, isWireless, essid) {
    if (iface === "")
        return "disconnected";
    return isWireless && essid !== "" ? "wifi" : "ethernet";
}

// Byte counters { rx, tx } for iface from /proc/net/dev; null when the
// interface is not listed.
function netDevBytes(text, iface) {
    for (const line of text.split("\n").slice(2)) {
        const m = /^\s*([^:\s]+):\s*(.*)$/.exec(line);
        if (!m || m[1] !== iface)
            continue;
        const f = m[2].trim().split(/\s+/).map(Number);
        return { rx: f[0], tx: f[8] };
    }
    return null;
}

// Bytes per second { rx, tx } between two samples { iface, time (ms), rx,
// tx }. Zero for a missing sample, a changed interface, no elapsed time or
// counters that went back (interface re-created).
function rate(prev, curr) {
    const zero = { rx: 0, tx: 0 };
    if (!prev || !curr || prev.iface !== curr.iface)
        return zero;
    const seconds = (curr.time - prev.time) / 1000;
    if (seconds <= 0 || curr.rx < prev.rx || curr.tx < prev.tx)
        return zero;
    return { rx: (curr.rx - prev.rx) / seconds, tx: (curr.tx - prev.tx) / seconds };
}
