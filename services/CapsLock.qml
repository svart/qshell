// Caps Lock state from the keyboard LED (niri sets it from the XKB state;
// Qt has no Caps Lock state). sysfs has no change events: read every
// 200 ms. Only the lock screen uses this.
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    property bool on: false
    // ".../input3::capslock/brightness"; "" without a Caps Lock LED.
    property string ledPath: ""

    Process {
        command: ["sh", "-c", "ls -d /sys/class/leds/*::capslock 2>/dev/null | head -n 1"]
        running: true
        stdout: StdioCollector {
            onStreamFinished: root.ledPath = text.trim() !== "" ? text.trim() + "/brightness" : ""
        }
    }

    FileView {
        id: led
        path: root.ledPath
        printErrors: false
        onLoaded: root.on = parseInt(text()) > 0
    }

    Timer {
        interval: 200
        running: root.ledPath !== ""
        repeat: true
        onTriggered: led.reload()
    }
}
