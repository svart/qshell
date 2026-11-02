// Times in other zones for the clock tooltip.
// QML's JS engine has no Intl and ignores toLocaleString's timeZone option
// (checked 2026-11-02), so zones are fixed UTC offsets. Use only zones without DST.
.pragma library

// A Date whose local getters (getHours, getDay, ...) show the time at UTC+offsetMinutes.
function inZone(date, offsetMinutes) {
    return new Date(date.getTime() + (offsetMinutes + date.getTimezoneOffset()) * 60000);
}

// A zone's day ("Today", "Tomorrow", "Yesterday") and its offset from local
// time ("+2h", "−6h", "+4h 30m", "same time"), for zone and local UTC
// offsets in minutes.
function relative(now, zoneOffsetMinutes, localOffsetMinutes) {
    const zone = inZone(now, zoneOffsetMinutes);
    const local = inZone(now, localOffsetMinutes);
    const dayIndex = d => Math.floor(Date.UTC(d.getFullYear(), d.getMonth(), d.getDate()) / 86400000);
    const days = dayIndex(zone) - dayIndex(local);
    const dayName = days > 0 ? "Tomorrow" : days < 0 ? "Yesterday" : "Today";
    const diff = zoneOffsetMinutes - localOffsetMinutes;
    if (diff === 0)
        return { day: dayName, offset: "same time" };
    const sign = diff > 0 ? "+" : "−";
    const h = Math.floor(Math.abs(diff) / 60);
    const m = Math.abs(diff) % 60;
    return { day: dayName, offset: sign + h + "h" + (m ? " " + m + "m" : "") };
}

