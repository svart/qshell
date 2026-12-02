pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs
import "../lib/solar.js" as SolarLib

Singleton {
    id: root

    readonly property var settings: Config.values.wallpaper
    readonly property bool active: Features.wallpaper && settings.earth
    readonly property bool hasLocation: settings.latitude !== null && settings.longitude !== null
    readonly property real now: Time.now.getTime()
    // The Settings preview shows the same illumination with Earth mode off.
    readonly property var sun: SolarLib.subsolarPoint(now)
    readonly property bool remote: settings.timeZone !== "local"
    readonly property string localDay: active && hasLocation && !remote ? Qt.formatDate(Time.now, "yyyy-MM-dd") : ""
    readonly property var localEvents: {
        if (localDay === "")
            return null;
        const parts = localDay.split("-").map(Number);
        const start = new Date(parts[0], parts[1] - 1, parts[2]);
        const end = new Date(parts[0], parts[1] - 1, parts[2] + 1);
        return SolarLib.events(start.getTime(), end.getTime(), settings.latitude, settings.longitude);
    }

    readonly property string remoteKey: active && hasLocation && remote
        ? JSON.stringify([settings.timeZone, settings.latitude, settings.longitude])
        : ""
    property var remoteDay: null
    readonly property bool remoteDayCurrent: remoteDay !== null && remoteDay.key === remoteKey
        && (!!remoteDay.error || (now >= remoteDay.start && now < remoteDay.end))
    readonly property string times: {
        if (!active || !hasLocation)
            return "";
        if (remote) {
            if (!remoteDayCurrent)
                return "Calculating sunrise and sunset…";
            if (remoteDay.error)
                return remoteDay.error;
            if (remoteDay.rise === null && remoteDay.set === null)
                return polarMessage(SolarLib.aboveHorizon(now, settings.latitude, settings.longitude));
            return formatEvents(remoteDay.rise, remoteDay.set) + "   ·   " + settings.timeZone;
        }
        if (!localEvents)
            return "";
        if (localEvents.state !== "events")
            return polarMessage(localEvents.state === "day");
        const rise = localEvents.rise === null ? null : Qt.formatTime(new Date(localEvents.rise), "hh:mm");
        const set = localEvents.set === null ? null : Qt.formatTime(new Date(localEvents.set), "hh:mm");
        return formatEvents(rise, set);
    }

    function polarMessage(day: bool): string {
        return day ? "Sun above the horizon all day" : "Sun below the horizon all day";
    }

    function formatEvents(rise: var, set: var): string {
        return "Sunrise " + (rise ?? "—") + "   ·   Sunset " + (set ?? "—");
    }

    function refreshZone() {
        if (remoteKey === "" || remoteDayCurrent || lookup.running)
            return;
        // The helper filters these candidates by civil date and formats
        // each event with its own offset, including on DST transition days.
        const span = 2 * 86400000;
        const candidates = SolarLib.crossings(now - span, now + span, settings.latitude, settings.longitude).times;
        lookup.key = remoteKey;
        lookup.exec(["timeout", "5s", "python3", Quickshell.shellPath("scripts/earth-timezone.py"),
            settings.timeZone, String(now), JSON.stringify(candidates)]);
    }

    onRemoteKeyChanged: Qt.callLater(refreshZone)
    onNowChanged: Qt.callLater(refreshZone)

    Process {
        id: lookup

        property string key: ""
        stdout: StdioCollector {
            id: output
        }
        onExited: code => {
            if (key === root.remoteKey) {
                try {
                    const result = code === 0 ? JSON.parse(output.text) : {};
                    result.key = key;
                    if (code !== 0)
                        result.error = code === 2 ? "Unknown time zone" : "Solar times unavailable";
                    root.remoteDay = result;
                } catch (_) {
                    root.remoteDay = { key: key, error: "Solar times unavailable" };
                }
            }
            Qt.callLater(root.refreshZone);
        }
    }
}
