// Times in other zones for the bar clock and the calendar.
// QML's JS engine has no Intl and ignores toLocaleString's timeZone option
// (checked 2026-11-02). So services/Time.qml reads the zone list from the
// system's tzdata and each zone's current UTC offset from `date`; here a
// zone's time is its offset applied to now.
.pragma library

// The system's zone (its offset comes from Date).
const LOCAL = { id: "local", city: "Local", local: true };

function localZone() {
    return LOCAL;
}

// The city of an IANA zone name: "America/Argentina/Buenos_Aires" ->
// "Buenos Aires", "Etc/UTC" -> "UTC".
function cityName(id) {
    return id.substring(id.lastIndexOf("/") + 1).replace(/_/g, " ");
}

function parseCountryNames(iso3166) {
    const countries = {};
    for (const line of iso3166.split("\n")) {
        const f = line.split("\t");
        if (line !== "" && line[0] !== "#" && f.length >= 2)
            countries[f[0]] = f[1];
    }
    return countries;
}

// Zones to choose from, from tzdata's zone.tab and country names:
// [{ id, city, country }] by city, plus UTC. Antarctic stations are left out.
function parseZoneTab(zoneTab, countries) {
    const out = [{ id: "Etc/UTC", city: "UTC", country: "" }];
    for (const line of zoneTab.split("\n")) {
        const f = line.split("\t");
        if (line === "" || line[0] === "#" || f.length < 3 || /^(Antarctica|Arctic)\//.test(f[2]))
            continue;
        out.push({ id: f[2], city: cityName(f[2]), country: countries[f[0]] || f[0] });
    }
    return out.sort((a, b) => a.city.localeCompare(b.city));
}

// `date +%z` output ("+0545", "-0300") in minutes; NaN if it is not one.
function parseOffset(text) {
    const m = /^([+-])(\d\d)(\d\d)$/.exec(text.trim());
    return m ? (m[1] === "-" ? -1 : 1) * (parseInt(m[2], 10) * 60 + parseInt(m[3], 10)) : NaN;
}

// The offsets script's output, lines "<id>\t<+hhmm>" or "<id>\t?" (no
// such zone): { offsets: { id: minutes }, missing: [id] }.
function parseOffsets(text) {
    const offsets = {};
    const missing = [];
    for (const line of text.split("\n")) {
        const f = line.split("\t");
        if (f.length !== 2)
            continue;
        const minutes = parseOffset(f[1]);
        if (isNaN(minutes))
            missing.push(f[0]);
        else
            offsets[f[0]] = minutes;
    }
    return { offsets: offsets, missing: missing };
}

// The added zones in the order added: { id, city, country, offsetMinutes }
// with offsetMinutes undefined while it is unknown.
function describe(ids, catalog, offsets) {
    return ids.map(id => {
        const entry = catalog.find(z => z.id === id);
        return {
            id: id,
            city: entry ? entry.city : cityName(id),
            country: entry ? entry.country : "",
            offsetMinutes: offsets[id]
        };
    });
}

// The zone whose time the bar shows, and the others for the calendar:
// local first, then the added zones (from describe()) whose offset is
// known. A bar zone without one, or not added, falls back to local.
function clockZones(zones, barId) {
    const known = zones.filter(z => z.offsetMinutes !== undefined);
    const bar = known.find(z => z.id === barId) || LOCAL;
    return { bar: bar, others: [LOCAL].concat(known).filter(z => z !== bar) };
}

// The added zone ids with one added at the end (once).
function addZone(ids, id) {
    return ids.indexOf(id) >= 0 ? ids.slice() : ids.concat([id]);
}

function removeZone(ids, id) {
    return ids.filter(i => i !== id);
}

// Catalog zones (parseZoneTab) that match every word of the query in the
// city, the country, the zone name or the UTC label ("utc+3", once its
// offset is known), case-insensitive, without the excluded ids. Cities
// that start with the query come first; the rest keep the catalog order.
function search(query, catalog, offsets, excludeIds) {
    const q = query.trim().toLowerCase();
    const words = q.split(/\s+/).filter(w => w !== "");
    const hits = catalog.filter(z => {
        if (excludeIds.indexOf(z.id) >= 0)
            return false;
        const label = offsets[z.id] === undefined ? "" : utcLabel(offsets[z.id]);
        const text = (z.city + " " + z.country + " " + z.id + " " + label).toLowerCase();
        return words.every(w => text.indexOf(w) >= 0);
    });
    if (q === "")
        return hits;
    const first = hits.filter(z => z.city.toLowerCase().startsWith(q));
    return first.concat(hits.filter(z => first.indexOf(z) < 0));
}

// The UTC offset in minutes of a zone from clockZones() at `now`.
function offsetOf(zone, now) {
    return zone.local ? -now.getTimezoneOffset() : zone.offsetMinutes;
}

// "UTC+3", "UTC−5", "UTC+5:45", "UTC" for an offset in minutes.
function utcLabel(offsetMinutes) {
    if (offsetMinutes === 0)
        return "UTC";
    const a = Math.abs(offsetMinutes);
    const m = a % 60;
    return "UTC" + (offsetMinutes > 0 ? "+" : "−") + Math.floor(a / 60) + (m ? ":" + String(m).padStart(2, "0") : "");
}

// A Date whose local getters (getHours, getDay, ...) show the time at UTC+offsetMinutes.
function inZone(date, offsetMinutes) {
    return new Date(date.getTime() + (offsetMinutes + date.getTimezoneOffset()) * 60000);
}

// A zone's day ("Today", "Tomorrow", "Yesterday") and its offset ("+2h",
// "−6h", "+4h 30m", "same time") from a reference zone (the calendar uses
// the bar's), for both UTC offsets in minutes.
function relative(now, zoneOffsetMinutes, refOffsetMinutes) {
    const zone = inZone(now, zoneOffsetMinutes);
    const ref = inZone(now, refOffsetMinutes);
    const dayIndex = d => Math.floor(Date.UTC(d.getFullYear(), d.getMonth(), d.getDate()) / 86400000);
    const days = dayIndex(zone) - dayIndex(ref);
    const dayName = days > 0 ? "Tomorrow" : days < 0 ? "Yesterday" : "Today";
    const diff = zoneOffsetMinutes - refOffsetMinutes;
    if (diff === 0)
        return { day: dayName, offset: "same time" };
    const sign = diff > 0 ? "+" : "−";
    const h = Math.floor(Math.abs(diff) / 60);
    const m = Math.abs(diff) % 60;
    return { day: dayName, offset: sign + h + "h" + (m ? " " + m + "m" : "") };
}

