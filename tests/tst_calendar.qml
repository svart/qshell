import QtQuick
import QtTest
import "../lib/calendar.js" as Calendar

TestCase {
    name: "Calendar"

    // Expected values from GNU `date +%W`.
    function test_weekNumberMonday_data() {
        return [
            { tag: "2026-01-01 Thu, before first Monday", date: new Date(2026, 0, 1), expected: 0 },
            { tag: "2026-01-04 Sun", date: new Date(2026, 0, 4), expected: 0 },
            { tag: "2026-01-05 first Monday", date: new Date(2026, 0, 5), expected: 1 },
            { tag: "2026-11-01 Sun", date: new Date(2026, 10, 1), expected: 43 },
            { tag: "2026-11-02 Mon", date: new Date(2026, 10, 2), expected: 44 },
            { tag: "2026-11-08 Sun", date: new Date(2026, 10, 8), expected: 44 },
            { tag: "2026-12-31 Thu", date: new Date(2026, 11, 31), expected: 52 },
            { tag: "2027-01-01 Fri", date: new Date(2027, 0, 1), expected: 0 },
            { tag: "2028-02-29 leap day", date: new Date(2028, 1, 29), expected: 9 },
            { tag: "2024-12-30 Mon, week 53", date: new Date(2024, 11, 30), expected: 53 },
        ];
    }

    function test_weekNumberMonday(data) {
        compare(Calendar.weekNumberMonday(data.date), data.expected);
    }

    // Layout matches `cal 11 2026` (Sunday first) and `cal -m 11 2026` (Monday first).
    function test_monthRows_sundayFirst() {
        const rows = Calendar.monthRows(2026, 10, 0);
        compare(rows.length, 5);
        compare(rows[0].days, [1, 2, 3, 4, 5, 6, 7]);
        compare(rows[4].days, [29, 30, 0, 0, 0, 0, 0]);
    }

    function test_monthRows_mondayFirst() {
        const rows = Calendar.monthRows(2026, 10, 1);
        compare(rows.length, 6);
        compare(rows[0].days, [0, 0, 0, 0, 0, 0, 1]);
        compare(rows[5].days, [30, 0, 0, 0, 0, 0, 0]);
    }

    // waybar: the first row is numbered by the 1st of the month, later rows by their first day.
    function test_monthRows_weekDates() {
        const rows = Calendar.monthRows(2026, 10, 1);
        compare(rows[0].weekDate.getDate(), 1);
        compare(rows[1].weekDate.getDate(), 2);
        compare(rows[5].weekDate.getDate(), 30);
    }

    function test_weekdayOrder() {
        compare(Calendar.weekdayOrder(0), [0, 1, 2, 3, 4, 5, 6]);
        compare(Calendar.weekdayOrder(1), [1, 2, 3, 4, 5, 6, 0]);
    }

    // Expected values from GNU `date +%V` (ISO 8601: Monday first, week 1
    // holds the year's first Thursday).
    function test_isoWeek_data() {
        return [
            { tag: "2026-01-01 Thu", date: new Date(2026, 0, 1), expected: 1 },
            { tag: "2026-11-01 Sun", date: new Date(2026, 10, 1), expected: 44 },
            { tag: "2026-11-02 Mon", date: new Date(2026, 10, 2), expected: 45 },
            { tag: "2026-12-28 Mon, week 53", date: new Date(2026, 11, 28), expected: 53 },
            { tag: "2027-01-01 Fri belongs to 2026 week 53", date: new Date(2027, 0, 1), expected: 53 },
            { tag: "2027-01-04 Mon", date: new Date(2027, 0, 4), expected: 1 },
            { tag: "2024-12-30 Mon belongs to 2025 week 1", date: new Date(2024, 11, 30), expected: 1 },
            { tag: "2021-01-03 Sun", date: new Date(2021, 0, 3), expected: 53 },
        ];
    }

    function test_isoWeek(data) {
        compare(Calendar.isoWeek(data.date), data.expected);
    }

    function test_shiftMonth() {
        compare(Calendar.shiftMonth(2026, 10, 1), { year: 2026, month: 11 });
        compare(Calendar.shiftMonth(2026, 11, 1), { year: 2027, month: 0 });
        compare(Calendar.shiftMonth(2026, 0, -1), { year: 2025, month: 11 });
    }
}
