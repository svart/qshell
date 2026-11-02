// Spike (Task 1): does FileView read /proc and sysfs files, and when is the new text available?
// Finding: reload() is asynchronous; text() right after reload() returns the previous contents.
// Read the text in onLoaded instead. Run: qs -p spikes/fileview.qml  (stop with Ctrl-C)
import QtQuick
import Quickshell
import Quickshell.Io

ShellRoot {
    FileView {
        id: stat
        path: "/proc/stat"
        onLoaded: console.log("onLoaded:", JSON.stringify(text().split("\n")[0]))
    }
    FileView {
        id: brightness
        path: "/sys/class/backlight/intel_backlight/brightness"
        onLoaded: console.log("onLoaded brightness:", JSON.stringify(text()))
    }

    Timer {
        interval: 1500
        running: true
        repeat: true
        onTriggered: {
            stat.reload();
            brightness.reload();
            console.log("after reload():", JSON.stringify(stat.text().split("\n")[0]));
        }
    }
}
