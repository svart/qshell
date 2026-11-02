// Month grid and week numbers for the clock tooltip, matching waybar's calendar.
.pragma library

// strftime %W: week of the year with Monday as the first day;
// days before the year's first Monday are week 0.
function weekNumberMonday(date) {
    const day = new Date(date.getFullYear(), date.getMonth(), date.getDate());
    const yearStart = new Date(date.getFullYear(), 0, 1);
    const yday = Math.round((day - yearStart) / 86400000); // round: DST days are 23h/25h
    const daysSinceMonday = (date.getDay() + 6) % 7;
    return Math.floor((yday + 7 - daysSinceMonday) / 7);
}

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
