// Current time, updated every minute, and the extra zones shown in the clock tooltip.
pragma Singleton
import QtQuick
import Quickshell

Singleton {
    // clock.date is briefly undefined while the config reloads.
    readonly property date now: clock.date ?? new Date()

    // Fixed UTC offsets (see lib/tz.js); only zones without DST.
    readonly property var zones: [
        { name: "MSK", city: "Moscow", offsetMinutes: 3 * 60 },
        { name: "CST", city: "Shanghai", offsetMinutes: 8 * 60 },
    ]

    SystemClock {
        id: clock
        precision: SystemClock.Minutes
    }
}
