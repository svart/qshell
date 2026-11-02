// Current time, updated every minute, and the extra zones shown in the clock tooltip.
pragma Singleton
import QtQuick
import Quickshell

Singleton {
    readonly property date now: clock.date

    // Fixed UTC offsets (see lib/tz.js); only zones without DST.
    readonly property var zones: [
        { name: "MSK", offsetMinutes: 3 * 60 },
        { name: "CST", offsetMinutes: 8 * 60 },
    ]

    SystemClock {
        id: clock
        precision: SystemClock.Minutes
    }
}
