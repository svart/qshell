// Current time, updated every minute, and which zones the clock shows:
// the bar's zone and the others for the calendar (settings: Config.clock).
// QML has no time zone database, so the zone list comes from tzdata's
// zone.tab and each zone's current UTC offset from `date +%z`: for the
// added zones at start, on a change and every minute (a DST change shows
// within a minute); for every zone when the settings' Add dialog opens.
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs
import "../lib/tz.js" as Tz

Singleton {
    id: root

    readonly property string zoneinfo: "/usr/share/zoneinfo"
    // Prints "<id>\t<+hhmm>" per argument, "<id>\t?" for a zone tzdata does
    // not have (date would silently use UTC for it).
    readonly property string offsetsScript: 'for z; do if [ -f "' + zoneinfo + '/$z" ]; then printf "%s\\t%s\\n" "$z" "$(TZ="$z" date +%z)"; else printf "%s\\t?\\n" "$z"; fi; done'

    // clock.date is briefly undefined while the config reloads.
    readonly property date now: clock.date ?? new Date()
    readonly property var addedIds: Config.values.clock.zones
    property string zoneTabText: ""
    property string isoText: ""
    readonly property var countryNames: Tz.parseCountryNames(isoText)
    // Zones to choose from: [{ id, city, country }] by city.
    readonly property var catalog: Tz.parseZoneTab(zoneTabText, countryNames)
    // { id: minutes } for the added zones; added ids tzdata does not have.
    property var offsets: ({})
    property var missing: []
    // { id: minutes } for every catalog zone, read by loadCatalogOffsets().
    property var catalogOffsets: ({})
    property bool refreshAgain: false

    // [{ id, city, country, offsetMinutes }] in the order added.
    readonly property var addedZones: Tz.describe(addedIds, catalog, offsets)
    // { bar: zone, others: [zone] }; local is { id: "local", city: "Local", local: true }.
    readonly property var clockZones: Tz.clockZones(addedZones, Config.values.clock.barZone)
    readonly property var barZone: clockZones.bar
    // The bar zone's date and time: local getters show its wall clock.
    readonly property date barNow: barZone.local ? now : Tz.inZone(now, barZone.offsetMinutes)

    function refreshOffsets() {
        if (addedIds.length === 0) {
            offsets = {};
            missing = [];
        } else if (added.running) {
            refreshAgain = true;
        } else {
            added.command = ["sh", "-c", offsetsScript, "sh"].concat(addedIds);
            added.running = true;
        }
    }

    function loadCatalogOffsets() {
        if (all.running || catalog.length === 0)
            return;
        all.command = ["sh", "-c", offsetsScript, "sh"].concat(catalog.map(z => z.id));
        all.running = true;
    }

    onAddedIdsChanged: refreshOffsets()
    onNowChanged: refreshOffsets()
    Component.onCompleted: refreshOffsets()

    SystemClock {
        id: clock
        precision: SystemClock.Minutes
    }

    FileView {
        path: root.zoneinfo + "/zone.tab"
        onLoaded: root.zoneTabText = text()
    }

    FileView {
        path: root.zoneinfo + "/iso3166.tab"
        onLoaded: root.isoText = text()
    }

    Process {
        id: added
        stdout: StdioCollector {
            onStreamFinished: {
                const r = Tz.parseOffsets(text);
                if (JSON.stringify(r.missing) !== JSON.stringify(root.missing) && r.missing.length > 0)
                    console.warn("time: no such zone in", root.zoneinfo + ":", r.missing.join(", "));
                root.offsets = r.offsets;
                root.missing = r.missing;
            }
        }
        onExited: {
            if (root.refreshAgain) {
                root.refreshAgain = false;
                root.refreshOffsets();
            }
        }
    }

    Process {
        id: all
        stdout: StdioCollector {
            onStreamFinished: root.catalogOffsets = Tz.parseOffsets(text).offsets
        }
    }
}
