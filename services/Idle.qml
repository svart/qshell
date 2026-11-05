// Idle setup from the user settings (Config). The shell only writes
// $XDG_CONFIG_HOME/qshell/swayidle.conf (lib/idle.js) and restarts
// qshell-idle.service (swayidle), so the timers keep running while the
// shell is down. shell.qml creates this when Features.idle is on (`make
// run` has it off: the dev instance must not change the real setup).
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs
import "../lib/idle.js" as IdleLib

Singleton {
    id: root

    readonly property string configHome: Quickshell.env("XDG_CONFIG_HOME") || Quickshell.env("HOME") + "/.config"
    readonly property string swayidlePath: configHome + "/qshell/swayidle.conf"
    readonly property string swayidleText: IdleLib.swayidleConfig(Config.values.idle)
    property bool swayidleChecked: false
    // qshell-idle.service: "active", "inactive", "failed", "not-installed",
    // ... ("" until checked).
    property string serviceState: ""

    function checkService() {
        checkServiceProc.running = true;
    }

    onSwayidleTextChanged: writeSwayidle.restart()

    FileView {
        id: swayidleFile
        path: root.swayidlePath
        printErrors: false
        atomicWrites: true
        onLoaded: {
            root.swayidleChecked = true;
            writeSwayidle.restart();
        }
        onLoadFailed: {
            root.swayidleChecked = true;
            writeSwayidle.restart();
        }
        onSaved: restartService.running = true
        onSaveFailed: error => console.warn("idle: cannot write", root.swayidlePath + ":", FileViewError.toString(error))
    }

    Timer {
        id: writeSwayidle
        interval: 300
        onTriggered: {
            if (root.swayidleChecked && swayidleFile.text() !== root.swayidleText)
                makeSwayidleDir.running = true;
        }
    }

    Process {
        id: makeSwayidleDir
        command: ["install", "-d", root.configHome + "/qshell"]
        onExited: code => {
            if (code === 0)
                swayidleFile.setText(root.swayidleText);
            else
                console.warn("idle: cannot create", root.configHome + "/qshell");
        }
    }

    // swayidle reads its file only at start.
    Process {
        id: restartService
        command: ["systemctl", "--user", "restart", "qshell-idle.service"]
        onExited: code => {
            if (code !== 0)
                console.warn("idle: cannot restart qshell-idle.service; is it installed (make install)?");
            root.checkService();
        }
    }

    Process {
        id: checkServiceProc
        command: ["systemctl", "--user", "show", "-p", "LoadState,ActiveState", "qshell-idle.service"]
        running: true
        stdout: StdioCollector {
            onStreamFinished: root.serviceState = IdleLib.serviceState(text)
        }
    }
}
