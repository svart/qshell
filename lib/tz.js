// Times in other zones for the clock tooltip.
// QML's JS engine has no Intl and ignores toLocaleString's timeZone option
// (checked 2026-11-02), so zones are fixed UTC offsets. Use only zones without DST.
.pragma library

// A Date whose local getters (getHours, getDay, ...) show the time at UTC+offsetMinutes.
function inZone(date, offsetMinutes) {
    return new Date(date.getTime() + (offsetMinutes + date.getTimezoneOffset()) * 60000);
}
