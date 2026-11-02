// Battery like waybar's: level icon, capacity, time; charging and full
// variants; blinks white at warning and red at critical when not charging.
import QtQuick
import qs
import qs.components
import qs.services as Services
import "../lib/battery.js" as BatteryLib

BarText {
    id: root

    readonly property var info: ({
            status: Services.Battery.status,
            capacity: Services.Battery.capacity,
            seconds: Services.Battery.seconds
        })
    readonly property bool critical: Services.Battery.level === "critical"

    visible: Services.Battery.ready
    text: BatteryLib.label(info, Theme.batteryFormats, Services.Battery.states)

    // Blink: background and text color animate to the alarm colors and back.
    property color blinkBackground: "transparent"
    color: Theme.foreground

    Rectangle {
        anchors.fill: parent
        z: -1
        color: root.blinkBackground
    }

    SequentialAnimation {
        running: Services.Battery.blinking
        loops: Animation.Infinite
        onRunningChanged: {
            if (!running) {
                root.blinkBackground = "transparent";
                root.color = Theme.foreground;
            }
        }

        ParallelAnimation {
            ColorAnimation {
                target: root
                property: "blinkBackground"
                to: root.critical ? Theme.batteryCriticalBackground : Theme.batteryWarningBackground
                duration: Theme.batteryBlinkDuration
            }
            ColorAnimation {
                target: root
                property: "color"
                to: root.critical ? Theme.batteryCriticalText : Theme.batteryWarningText
                duration: Theme.batteryBlinkDuration
            }
        }
        ParallelAnimation {
            ColorAnimation {
                target: root
                property: "blinkBackground"
                to: "transparent"
                duration: Theme.batteryBlinkDuration
            }
            ColorAnimation {
                target: root
                property: "color"
                to: Theme.foreground
                duration: Theme.batteryBlinkDuration
            }
        }
    }

    HoverHandler {
        id: hover
    }

    Tooltip {
        target: root
        hovered: hover.hovered

        ThemedText {
            text: BatteryLib.tooltip(root.info, Theme.batteryFormats)
        }
    }
}
