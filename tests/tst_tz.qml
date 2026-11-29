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

    // Day and offset relative to a reference zone (the bar's), for the calendar's world clocks.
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

    // Bar on Shanghai (UTC+8) at 20:10 UTC (04:10 tomorrow there): local
    // CET is yesterday and 7 h behind it.
    function test_relative_toBarZone() {
        const late = new Date(Date.UTC(2026, 10, 2, 20, 10));
        compare(Tz.relative(late, 60, 480), { day: "Yesterday", offset: "−7h" });
        compare(Tz.relative(late, 180, 480), { day: "Yesterday", offset: "−5h" });
    }

    readonly property string zoneTab: "# comment\nRU\t+5545+03735\tEurope/Moscow\tMSK+00 - Moscow area\n" + "AR\t-3436-05827\tAmerica/Argentina/Buenos_Aires\tBuenos Aires (BA, CF)\n" + "AQ\t-7750+16636\tAntarctica/McMurdo\tNew Zealand time\n" + "NP\t+2743+08519\tAsia/Kathmandu\n"
    readonly property string iso: "# comment\nRU\tRussia\nAR\tArgentina\nNP\tNepal\n"

    readonly property var countryNames: Tz.parseCountryNames(iso)

    function test_cityName() {
        compare(Tz.cityName("Europe/Moscow"), "Moscow");
        compare(Tz.cityName("America/Argentina/Buenos_Aires"), "Buenos Aires");
        compare(Tz.cityName("Etc/UTC"), "UTC");
    }

    function test_parseZoneTab() {
        compare(Tz.parseZoneTab(zoneTab, countryNames), [
            { id: "America/Argentina/Buenos_Aires", city: "Buenos Aires", country: "Argentina" },
            { id: "Asia/Kathmandu", city: "Kathmandu", country: "Nepal" },
            { id: "Europe/Moscow", city: "Moscow", country: "Russia" },
            { id: "Etc/UTC", city: "UTC", country: "" }
        ], "by city, UTC added, Antarctica left out");
        compare(Tz.parseZoneTab("", {}), [{ id: "Etc/UTC", city: "UTC", country: "" }], "no files");
    }

    function test_parseOffset() {
        compare(Tz.parseOffset("+0300\n"), 180);
        compare(Tz.parseOffset("-0330"), -210);
        compare(Tz.parseOffset("+0545"), 345);
        verify(isNaN(Tz.parseOffset("?")));
        verify(isNaN(Tz.parseOffset("")));
    }

    function test_parseOffsets() {
        compare(Tz.parseOffsets("Europe/Moscow\t+0300\nAsia/Kathmandu\t+0545\nFoo/Bar\t?\n"), {
            offsets: { "Europe/Moscow": 180, "Asia/Kathmandu": 345 },
            missing: ["Foo/Bar"]
        });
        compare(Tz.parseOffsets(""), { offsets: {}, missing: [] });
    }

    function test_describe() {
        const catalog = Tz.parseZoneTab(zoneTab, countryNames);
        const z = Tz.describe(["Europe/Moscow", "Asia/Tokyo"], catalog, { "Europe/Moscow": 180 });
        compare(z[0], { id: "Europe/Moscow", city: "Moscow", country: "Russia", offsetMinutes: 180 });
        compare(z[1].city, "Tokyo", "a zone not in the catalog still has a city");
        compare(z[1].offsetMinutes, undefined, "offset not known yet");
    }

    function zones(ids) {
        return Tz.describe(ids, [], { "Europe/Moscow": 180, "Asia/Shanghai": 480, "Asia/Tokyo": 540 });
    }

    function test_clockZones_localInBar() {
        const z = Tz.clockZones(zones(["Asia/Shanghai", "Europe/Moscow"]), "local");
        verify(z.bar.local);
        compare(z.others.map(o => o.id), ["Asia/Shanghai", "Europe/Moscow"], "the order added; local is in the bar");
    }

    function test_clockZones_zoneInBar() {
        const z = Tz.clockZones(zones(["Europe/Moscow", "Asia/Shanghai"]), "Asia/Shanghai");
        compare(z.bar.id, "Asia/Shanghai");
        compare(z.bar.offsetMinutes, 480);
        compare(z.others.map(o => o.id), ["local", "Europe/Moscow"], "local moves to the calendar");
    }

    function test_clockZones_fallBackToLocal() {
        verify(Tz.clockZones(zones(["Europe/Moscow"]), "Asia/Tokyo").bar.local, "a zone not added is not in the bar");
        verify(Tz.clockZones(zones(["Foo/Bar"]), "Foo/Bar").bar.local, "nor one without an offset");
        compare(Tz.clockZones(zones(["Foo/Bar", "Asia/Tokyo"]), "Asia/Tokyo").others.map(o => o.id), ["local"], "zones without an offset are skipped");
    }

    function test_addRemove() {
        compare(Tz.addZone(["Asia/Tokyo"], "Europe/Moscow"), ["Asia/Tokyo", "Europe/Moscow"], "added at the end");
        compare(Tz.addZone(["Asia/Tokyo"], "Asia/Tokyo"), ["Asia/Tokyo"], "only once");
        compare(Tz.removeZone(["Asia/Tokyo", "Europe/Moscow"], "Asia/Tokyo"), ["Europe/Moscow"]);
        compare(Tz.removeZone(["Asia/Tokyo"], "nope"), ["Asia/Tokyo"]);
    }

    function test_search() {
        const catalog = Tz.parseZoneTab(zoneTab, countryNames);
        const offsets = { "Asia/Kathmandu": 345 };
        const ids = q => Tz.search(q, catalog, offsets, []).map(z => z.id);
        compare(ids("").length, catalog.length, "an empty query lists every zone");
        compare(ids("moscow"), ["Europe/Moscow"], "by city");
        compare(ids("  MOSCOW "), ["Europe/Moscow"], "case and spaces do not matter");
        compare(ids("nepal"), ["Asia/Kathmandu"], "by country");
        compare(ids("utc+5:45"), ["Asia/Kathmandu"], "by UTC label once the offset is known");
        compare(ids("argentina/"), ["America/Argentina/Buenos_Aires"], "by zone name");
        compare(ids("buenos ar"), ["America/Argentina/Buenos_Aires"], "every word must match");
        compare(ids("zzz"), []);
        compare(Tz.search("moscow", catalog, offsets, ["Europe/Moscow"]).length, 0, "added zones are left out");
    }

    function test_search_cityPrefixFirst() {
        // "u": only UTC starts with it; the others contain it.
        const catalog = Tz.parseZoneTab(zoneTab, countryNames);
        compare(Tz.search("u", catalog, {}, []).map(z => z.city), ["UTC", "Buenos Aires", "Kathmandu", "Moscow"]);
    }

    function test_offsetOf() {
        const now = new Date(Date.UTC(2026, 10, 2, 12, 0));
        compare(Tz.offsetOf(zones(["Europe/Moscow"])[0], now), 180);
        compare(Tz.offsetOf(Tz.localZone(), now), -now.getTimezoneOffset());
    }

    function test_utcLabel() {
        compare(Tz.utcLabel(0), "UTC");
        compare(Tz.utcLabel(180), "UTC+3");
        compare(Tz.utcLabel(-300), "UTC−5");
        compare(Tz.utcLabel(345), "UTC+5:45");
        compare(Tz.utcLabel(-570), "UTC−9:30");
    }
}
