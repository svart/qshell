import QtQuick
import QtTest
import "../lib/tz.js" as Tz

TestCase {
    name: "Tz"

    // Expected values from `TZ=... date -d <utc> '+%a %H:%M'`. Must hold in any local time zone.
    function test_inZone_moscow() {
        const t = Tz.inZone(new Date(Date.UTC(2026, 10, 2, 8, 35)), 180);
        compare(t.getHours(), 11);
        compare(t.getMinutes(), 35);
        compare(t.getDay(), 1);
    }

    function test_inZone_shanghai_next_day() {
        const t = Tz.inZone(new Date(Date.UTC(2026, 10, 2, 20, 10)), 480);
        compare(t.getHours(), 4);
        compare(t.getMinutes(), 10);
        compare(t.getDate(), 3);
        compare(t.getDay(), 2);
    }
}
