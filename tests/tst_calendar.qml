import QtQuick
import QtTest
import "../lib/calendar.js" as Calendar

TestCase {
    name: "Calendar"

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

    function test_dayKey() {
        compare(Calendar.dayKey(1970, 0, 1), 0);
        compare(Calendar.dayKey(2026, 10, 2) - Calendar.dayKey(2026, 9, 31), 2);
        // Europe DST starts 2026-03-29 and ends 2026-10-25.
        compare(Calendar.dayKey(2026, 2, 30) - Calendar.dayKey(2026, 2, 29), 1);
        compare(Calendar.dayKey(2026, 9, 26) - Calendar.dayKey(2026, 9, 25), 1);
        compare(Calendar.dayKey(2027, 0, 1) - Calendar.dayKey(2026, 11, 31), 1);
    }

    // 8 columns of 40 px, rows 36 px apart, 16 cells (2 rows).
    function test_cellIndexAt() {
        compare(Calendar.cellIndexAt(0, 0, 40, 36, 8, 16), 0);
        compare(Calendar.cellIndexAt(39.9, 35.9, 40, 36, 8, 16), 0);
        compare(Calendar.cellIndexAt(40, 36, 40, 36, 8, 16), 9);
        compare(Calendar.cellIndexAt(319, 71, 40, 36, 8, 16), 15);
        compare(Calendar.cellIndexAt(-1, 0, 40, 36, 8, 16), -1);
        compare(Calendar.cellIndexAt(320, 0, 40, 36, 8, 16), -1);
        compare(Calendar.cellIndexAt(0, 72, 40, 36, 8, 16), -1);
    }

    // November 2026, Monday first: row 0 is blank until Sunday the 1st.
    function test_rangeSegments() {
        const k = d => Calendar.dayKey(2026, 10, d);
        const rows = Calendar.monthRows(2026, 10, 1).map(r => r.days.map(d => d ? k(d) : -1));
        compare(Calendar.rangeSegments(rows, -1, -1), []);
        compare(Calendar.rangeSegments(rows, k(3), k(3)), [{ row: 1, from: 1, to: 1 }]);
        compare(Calendar.rangeSegments(rows, k(5), k(18)), [
            { row: 1, from: 3, to: 6 },
            { row: 2, from: 0, to: 6 },
            { row: 3, from: 0, to: 2 }
        ]);
        // A range from another month leaves no band; one ending in it clips.
        compare(Calendar.rangeSegments(rows, k(-10), k(-5)), []);
        compare(Calendar.rangeSegments(rows, k(-3), k(1)), [{ row: 0, from: 6, to: 6 }]);
    }
}
