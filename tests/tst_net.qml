import QtQuick
import QtTest
import "../lib/net.js" as Net

TestCase {
    name: "Net"

    // /proc/net/route on this laptop (2026-11-02): wlan0 default, Meta (clash) /30.
    readonly property string route: "Iface\tDestination\tGateway \tFlags\tRefCnt\tUse\tMetric\tMask\t\tMTU\tWindow\tIRTT\n" + "wlan0\t00000000\t017CF707\t0003\t0\t0\t103\t00000000\t0\t0\t0\n" + "wlan0\t007CF707\t00000000\t0001\t0\t0\t103\t00FEFFFF\t0\t0\t0\n" + "Meta\t000012C6\t00000000\t0001\t0\t0\t0\tFCFFFFFF\t0\t0\t0\n"

    function test_defaultRouteIface() {
        compare(Net.defaultRouteIface(route), "wlan0");
        compare(Net.defaultRouteIface("Iface\tDestination\n"), "", "no default route");
        const two = route + "enp0s1\t00000000\t0100A8C0\t0003\t0\t0\t50\t00000000\t0\t0\t0\n";
        compare(Net.defaultRouteIface(two), "enp0s1", "lowest metric wins");
        const tie = route + "enp0s1\t00000000\t0100A8C0\t0003\t0\t0\t103\t00000000\t0\t0\t0\n";
        compare(Net.defaultRouteIface(tie), "wlan0", "tie keeps the first");
    }

    readonly property string wireless: "Inter-| sta-|   Quality        |   Discarded packets               | Missed | WE\n" + " face | tus | link level noise |  nwid  crypt   frag  retry   misc | beacon | 22\n" + " wlan0: 0000   68.  -42.  -256        0      0      0      0      0        0\n"

    function test_wirelessSignal() {
        compare(Net.wirelessSignal(wireless, "wlan0"), -42);
        compare(Net.wirelessSignal(wireless, "enp0s1"), null, "not wireless");
    }

    // waybar: 100 - |dBm - (-45)| / 45 * 100, truncated, clamped.
    function test_signalPercent() {
        compare(Net.signalPercent(-42), 93);
        compare(Net.signalPercent(-45), 100);
        compare(Net.signalPercent(-67), 51);
        compare(Net.signalPercent(-90), 0);
        compare(Net.signalPercent(-100), 0);
        compare(Net.signalPercent(-20), 44, "too strong also drops (waybar)");
    }

    function test_parseIwLink() {
        compare(Net.parseIwLink("Connected to 74:4d:6d:78:14:92 (on wlan0)\n\tSSID: Huawei-Guest\n\tfreq: 2412.0\n"), "Huawei-Guest");
        compare(Net.parseIwLink("Not connected.\n"), "");
    }

    function test_state() {
        compare(Net.state("", false, ""), "disconnected");
        compare(Net.state("wlan0", true, "Huawei-Guest"), "wifi");
        compare(Net.state("wlan0", true, ""), "ethernet", "no SSID yet: waybar calls it ethernet");
        compare(Net.state("enp0s1", false, ""), "ethernet");
    }

    // /proc/net/dev on this laptop (2026-11-05), trimmed.
    readonly property string dev: "Inter-|   Receive                                                |  Transmit\n" + " face |bytes    packets errs drop fifo frame compressed multicast|bytes    packets errs drop fifo colls carrier compressed\n" + "    lo: 16595273322 2605649    0    0    0     0          0         0 16595273322 2605649    0    0    0     0       0          0\n" + " wlan0: 6392875386 6056550    0    0    0     0          0         0 1429008494 2960311    0  374    0     0       0          0\n"

    function test_netDevBytes() {
        compare(Net.netDevBytes(dev, "wlan0"), { rx: 6392875386, tx: 1429008494 });
        compare(Net.netDevBytes(dev, "enp0s1"), null, "no such interface");
        compare(Net.netDevBytes(dev, ""), null, "no default route");
    }

    function test_rate() {
        const a = { iface: "wlan0", time: 1000, rx: 1000, tx: 500 };
        compare(Net.rate(a, { iface: "wlan0", time: 3000, rx: 5000, tx: 700 }), { rx: 2000, tx: 100 }, "bytes per second");
        compare(Net.rate(null, a), { rx: 0, tx: 0 }, "first sample");
        compare(Net.rate(a, null), { rx: 0, tx: 0 }, "interface gone");
        compare(Net.rate(a, { iface: "enp0s1", time: 3000, rx: 9000, tx: 9000 }), { rx: 0, tx: 0 }, "interface changed");
        compare(Net.rate(a, { iface: "wlan0", time: 3000, rx: 10, tx: 10 }), { rx: 0, tx: 0 }, "counters reset");
        compare(Net.rate(a, { iface: "wlan0", time: 1000, rx: 5000, tx: 700 }), { rx: 0, tx: 0 }, "no time passed");
    }
}
