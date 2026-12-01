pragma Singleton
import QtQuick
import Quickshell
import qs
import "../lib/solar.js" as SolarLib

Singleton {
    id: root

    readonly property var settings: Config.values.wallpaper
    readonly property bool active: Features.wallpaper && settings.earth
    readonly property bool hasLocation: settings.latitude !== null && settings.longitude !== null
    readonly property var sun: active ? SolarLib.subsolarPoint(Time.now.getTime()) : null
    readonly property string localDay: active && hasLocation ? Qt.formatDate(Time.now, "yyyy-MM-dd") : ""
    readonly property var events: {
        if (localDay === "")
            return null;
        const parts = localDay.split("-").map(Number);
        const start = new Date(parts[0], parts[1] - 1, parts[2]);
        const end = new Date(parts[0], parts[1] - 1, parts[2] + 1);
        return SolarLib.events(start.getTime(), end.getTime(), settings.latitude, settings.longitude);
    }
    readonly property string times: {
        if (!events)
            return "";
        if (events.state === "day")
            return "Sun above the horizon all day";
        if (events.state === "night")
            return "Sun below the horizon all day";
        const rise = events.rise === null ? "—" : Qt.formatTime(new Date(events.rise), "hh:mm");
        const set = events.set === null ? "—" : Qt.formatTime(new Date(events.set), "hh:mm");
        return "Sunrise " + rise + "   ·   Sunset " + set;
    }
}
