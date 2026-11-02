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

    // Day and offset relative to local time, for the calendar's world clocks.
    function test_relative() {
        // 13:47 local at UTC+1 (CET) = 12:47 UTC.
        const now = new Date(Date.UTC(2026, 10, 2, 12, 47));
        compare(Tz.relative(now, 180, 60), { day: "Today", offset: "+2h" });
        compare(Tz.relative(now, 480, 60), { day: "Today", offset: "+7h" });
        compare(Tz.relative(now, 60, 60), { day: "Today", offset: "same time" });
        compare(Tz.relative(now, 330, 60), { day: "Today", offset: "+4h 30m" });
        compare(Tz.relative(now, -300, 60), { day: "Today", offset: "−6h" });
    }

    function test_relative_dayChanges() {
        // 20:10 UTC: Shanghai (UTC+8) is already tomorrow. 00:30 UTC: a UTC-8
        // zone is still yesterday.
        const late = new Date(Date.UTC(2026, 10, 2, 20, 10));
        compare(Tz.relative(late, 480, 60).day, "Tomorrow");
        const early = new Date(Date.UTC(2026, 10, 2, 0, 30));
        compare(Tz.relative(early, -480, 60).day, "Yesterday");
    }
}
