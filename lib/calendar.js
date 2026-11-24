// Continuous weeks and ISO week numbers for the calendar dropdown.
.pragma library

// Weekday numbers (0 = Sunday) in display order, starting at firstDow.
function weekdayOrder(firstDow) {
    const order = [];
    for (let i = 0; i < 7; i++)
        order.push((firstDow + i) % 7);
    return order;
}

// ISO 8601 week number: weeks start on Monday; week 1 holds the year's first
// Thursday (GNU date +%V).
function isoWeek(key) {
    const monday = weekStart(key);
    const thursday = dateFromKey(monday + 3);
    const firstWeek = weekStart(dayKey(thursday.getUTCFullYear(), 0, 4));
    return 1 + (monday - firstWeek) / 7;
}

// { year, month } moved by `delta` months (month 0-based).
function shiftMonth(year, month, delta) {
    const total = year * 12 + month + delta;
    return { year: Math.floor(total / 12), month: ((total % 12) + 12) % 12 };
}

// Day number (days since 1970-01-01) of a calendar date (month 0-based):
// consecutive dates differ by 1, also across DST changes and month ends.
function dayKey(year, month, day) {
    return Math.round(Date.UTC(year, month, day) / 86400000);
}

function dateFromKey(key) {
    return new Date(key * 86400000);
}

// Monday of the week containing key. The epoch was a Thursday.
function weekStart(key) {
    return key - (((key + 3) % 7 + 7) % 7);
}

// Count partial rows proportionally. In a six-week viewport the middle
// date belongs to the month covering the most space, even when three
// months are visible (the middle month then fills more than half).
function visibleMonth(firstWeek, topRow, rowCount) {
    const middle = dateFromKey(firstWeek + Math.floor((topRow + rowCount / 2) * 7));
    return { year: middle.getUTCFullYear(), month: middle.getUTCMonth() };
}

// With no selection show today; a marked range has no agenda.
function agendaDay(today, markStart, markEnd) {
    return markStart === markEnd ? (markStart ?? today) : null;
}
