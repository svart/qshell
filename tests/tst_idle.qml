import QtQuick
import QtTest
import "../lib/idle.js" as Idle

TestCase {
    name: "Idle"

    function test_minutesLabel() {
        compare(Idle.minutesLabel(0), "Never");
        compare(Idle.minutesLabel(5), "5 min");
        compare(Idle.minutesLabel(60), "1 h");
        compare(Idle.minutesLabel(90), "90 min");
        compare(Idle.minutesLabel(120), "2 h");
    }

    function test_minuteOptions() {
        const keys = o => o.map(x => x.key).join(",");
        compare(keys(Idle.minuteOptions([0, 5, 10], 5)), "0,5,10");
        compare(Idle.minuteOptions([0, 5, 10], 5)[0].label, "Never");
        compare(keys(Idle.minuteOptions([0, 5, 10], 7)), "0,5,7,10", "a hand-set value shows in order");
        compare(keys(Idle.minuteOptions([0, 5, 10], 25)), "0,5,10,25");
    }

    function test_suspendNote() {
        compare(Idle.suspendNote({ lockMinutes: 10, suspendMinutes: 40 }), "30 min after the lock");
        compare(Idle.suspendNote({ lockMinutes: 10, suspendMinutes: 70 }), "1 h after the lock");
        compare(Idle.suspendNote({ lockMinutes: 0, suspendMinutes: 40 }), "", "no lock");
        compare(Idle.suspendNote({ lockMinutes: 10, suspendMinutes: 0 }), "", "no suspend");
        compare(Idle.suspendNote({ lockMinutes: 30, suspendMinutes: 20 }), "before the lock");
        compare(Idle.suspendNote({ lockMinutes: 30, suspendMinutes: 30 }), "with the lock");
    }
}
