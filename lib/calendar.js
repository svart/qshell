// Month grid and ISO week numbers for the calendar dropdown.
.pragma library

// Weekday numbers (0 = Sunday) in display order, starting at firstDow.
function weekdayOrder(firstDow) {
    const order = [];
    for (let i = 0; i < 7; i++)
        order.push((firstDow + i) % 7);
    return order;
}

// Rows of a month (month is 0-based) with weeks starting at firstDow (0 = Sunday).
// Each row: { weekDate, days }, where days has 7 day numbers and 0 marks a blank cell.
// weekDate is the date waybar numbers the row by: the 1st of the month for the
// first row, the row's first day for the others.
function monthRows(year, month, firstDow) {
    const daysInMonth = new Date(year, month + 1, 0).getDate();
    const lead = (new Date(year, month, 1).getDay() - firstDow + 7) % 7;
    const cells = Math.ceil((lead + daysInMonth) / 7) * 7;
    const rows = [];
    for (let i = 0; i < cells; i++) {
        const day = i - lead + 1;
        if (i % 7 === 0)
            rows.push({ weekDate: new Date(year, month, Math.max(day, 1)), days: [] });
        rows[rows.length - 1].days.push(day >= 1 && day <= daysInMonth ? day : 0);
    }
    return rows;
}

// ISO 8601 week number: weeks start on Monday; week 1 holds the year's first
// Thursday (GNU date +%V).
function isoWeek(date) {
    const day = new Date(Date.UTC(date.getFullYear(), date.getMonth(), date.getDate()));
    const dayNum = (day.getUTCDay() + 6) % 7; // Monday = 0
    day.setUTCDate(day.getUTCDate() - dayNum + 3); // Thursday of this week
    const firstThursday = new Date(Date.UTC(day.getUTCFullYear(), 0, 4));
    const firstDayNum = (firstThursday.getUTCDay() + 6) % 7;
    firstThursday.setUTCDate(firstThursday.getUTCDate() - firstDayNum + 3);
    return 1 + Math.round((day - firstThursday) / (7 * 86400000));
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

// Index of the grid cell under (x, y) for cells laid out row by row, or -1
// outside the grid.
function cellIndexAt(x, y, cellWidth, rowPitch, columns, count) {
    if (x < 0 || y < 0)
        return -1;
    const col = Math.floor(x / cellWidth);
    const index = Math.floor(y / rowPitch) * columns + col;
    return col < columns && index < count ? index : -1;
}

// Parts of the marked range [first, last] (day keys) on each grid row, one
// band per row. rowKeys: per row the 7 day keys, -1 for blank cells.
// Returns [{ row, from, to }] with from/to the first and last marked column.
function rangeSegments(rowKeys, first, last) {
    const out = [];
    if (first < 0)
        return out;
    rowKeys.forEach((keys, row) => {
        let from = -1, to = -1;
        keys.forEach((key, col) => {
            if (key >= first && key <= last) {
                if (from < 0)
                    from = col;
                to = col;
            }
        });
        if (from >= 0)
            out.push({ row: row, from: from, to: to });
    });
    return out;
}
