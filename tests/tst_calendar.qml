import QtQuick
import QtTest
import "../lib/calendar.js" as Calendar

TestCase {
    name: "Calendar"

    function test_agendaDay() {
        compare(Calendar.agendaDay(20600, null, null), 20600);
        compare(Calendar.agendaDay(20600, 20603, 20603), 20603);
        compare(Calendar.agendaDay(20600, 20603, 20604), null);
        compare(Calendar.agendaDay(20600, 20604, 20603), null);
    }

    function test_weekStart() {
        compare(Calendar.weekStart(Calendar.dayKey(2027, 0, 1)), Calendar.dayKey(2026, 11, 28));
        compare(Calendar.weekStart(Calendar.dayKey(2026, 11, 28)), Calendar.dayKey(2026, 11, 28));
        compare(Calendar.weekStart(Calendar.dayKey(1969, 11, 20)), Calendar.dayKey(1969, 11, 15));
    }

    function test_visibleMonth() {
        const first = Calendar.dayKey(2026, 10, 30);
        // In a six-row view starting November 30, December fills the most space.
        compare(Calendar.visibleMonth(first, 0, 6), { year: 2026, month: 11 });
        // January 1 is four days into its row. The switch happens partway through scrolling.
        compare(Calendar.visibleMonth(first, 1.5, 6), { year: 2026, month: 11 });
        compare(Calendar.visibleMonth(first, 1.6, 6), { year: 2027, month: 0 });
        const february = Calendar.dayKey(2027, 1, 1);
        compare(Calendar.visibleMonth(february, 0, 6), { year: 2027, month: 1 });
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
        const date = data.date;
        compare(Calendar.isoWeek(Calendar.dayKey(date.getFullYear(), date.getMonth(), date.getDate())), data.expected);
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
}
