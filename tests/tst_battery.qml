import QtQuick
import QtTest
import "../lib/battery.js" as Battery

TestCase {
    name: "Battery"

    readonly property var states: ({ good: 95, warning: 20, critical: 10 })

    // UPower state names -> waybar status (battery.cpp precedence rules).
    function test_status_data() {
        return [
            { tag: "charging", state: "Charging", cap: 76, online: true, expected: "Charging" },
            { tag: "charging at 100 is full", state: "Charging", cap: 100, online: true, expected: "Full" },
            { tag: "fully charged", state: "FullyCharged", cap: 100, online: true, expected: "Full" },
            { tag: "discharging", state: "Discharging", cap: 50, online: false, expected: "Discharging" },
            { tag: "discharging on AC is plugged", state: "Discharging", cap: 50, online: true, expected: "Plugged" },
            { tag: "TLP threshold: not charging on AC", state: "PendingCharge", cap: 80, online: true, expected: "Plugged" },
            { tag: "not charging off AC", state: "PendingCharge", cap: 80, online: false, expected: "Not charging" },
            { tag: "pending discharge", state: "PendingDischarge", cap: 80, online: false, expected: "Discharging" },
            { tag: "unknown", state: "Unknown", cap: 80, online: false, expected: "Unknown" },
            { tag: "toString form: Pending Charge (TLP limit)", state: "Pending Charge", cap: 80, online: true, expected: "Plugged" },
            { tag: "toString form: Fully Charged", state: "Fully Charged", cap: 100, online: true, expected: "Full" },
            { tag: "toString form: Pending Discharge", state: "Pending Discharge", cap: 80, online: false, expected: "Discharging" },
        ];
    }

    function test_status(data) {
        compare(Battery.status(data.state, data.cap, data.online), data.expected);
    }

    // Smallest threshold that capacity is at or below.
    function test_levelState_data() {
        return [
            { tag: "97: none", cap: 97, expected: "" },
            { tag: "95: good", cap: 95, expected: "good" },
            { tag: "50: good", cap: 50, expected: "good" },
            { tag: "20: warning", cap: 20, expected: "warning" },
            { tag: "11: warning", cap: 11, expected: "warning" },
            { tag: "10: critical", cap: 10, expected: "critical" },
            { tag: "0: critical", cap: 0, expected: "critical" },
        ];
    }

    function test_levelState(data) {
        compare(Battery.levelState(data.cap, states), data.expected);
    }

    function test_formatTime() {
        compare(Battery.formatTime(13380, "{H}h{M}m"), "3h43m");
        compare(Battery.formatTime(1064, "{H}h{M}m"), "0h17m");
        compare(Battery.formatTime(0, "{H}h{M}m"), "", "unknown time: empty");
        compare(Battery.formatTime(59, "{H}h{M}m"), "", "under a minute: 0h0m is empty in waybar");
    }

    function test_statusLine() {
        compare(Battery.statusLine({ status: "Charging", seconds: 1064 }, 80), "Charging \u00b7 full in 0h 17m");
        compare(Battery.statusLine({ status: "Charging", seconds: 0 }, 80), "Charging");
        compare(Battery.statusLine({ status: "Discharging", seconds: 13380 }, 80), "On battery \u00b7 3h 43m left");
        compare(Battery.statusLine({ status: "Plugged", seconds: 0 }, 80), "Plugged in \u00b7 charge limit 80%");
        compare(Battery.statusLine({ status: "Plugged", seconds: 0 }, 100), "Plugged in");
        compare(Battery.statusLine({ status: "Full", seconds: 0 }, 80), "Fully charged");
    }
}
