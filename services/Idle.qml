// Lock and idle setup from the user settings (Config). The shell only
// writes files; swaylock and swayidle do the work, so locking keeps working
// while the shell is down. shell.qml creates this when Features.idle is on
// (`make run` has it off: the dev instance must not change the real setup).
//
// ~/.config/swaylock/config (lib/lock.js): read by every swaylock call.
// A file qshell did not write is left alone.
// $XDG_CONFIG_HOME/qshell/swayidle.conf (lib/idle.js): read by
// qshell-idle.service (swayidle), restarted after each write.
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs
import "../lib/lock.js" as Lock
import "../lib/idle.js" as IdleLib

Singleton {
    id: root

    readonly property string configHome: Quickshell.env("XDG_CONFIG_HOME") || Quickshell.env("HOME") + "/.config"
    readonly property string swaylockPath: configHome + "/swaylock/config"
    readonly property string swaylockText: Lock.swaylockConfig(Config.values.lock, Wallpaper.path)
    // The swaylock file was read (or found missing) once.
    property bool swaylockChecked: false
    // A swaylock file without qshell's mark: the lock options do nothing.
    property bool lockManagedElsewhere: false

    readonly property string swayidlePath: configHome + "/qshell/swayidle.conf"
    readonly property string swayidleText: IdleLib.swayidleConfig(Config.values.idle)
    property bool swayidleChecked: false
    // qshell-idle.service: "active", "inactive", "failed", "not-installed",
    // ... ("" until checked).
    property string serviceState: ""

    function checkService() {
        checkServiceProc.running = true;
    }

    onSwaylockTextChanged: writeSwaylock.restart()
    onSwayidleTextChanged: writeSwayidle.restart()

    FileView {
        id: swaylockFile
        path: root.swaylockPath
        printErrors: false
        atomicWrites: true
        onLoaded: {
            root.lockManagedElsewhere = !Lock.isGenerated(text());
            if (root.lockManagedElsewhere)
                console.warn("idle:", root.swaylockPath, "was not written by qshell; the lock options are not applied");
            root.swaylockChecked = true;
            writeSwaylock.restart();
        }
        // No file yet.
        onLoadFailed: {
            root.lockManagedElsewhere = false;
            root.swaylockChecked = true;
            writeSwaylock.restart();
        }
        onSaveFailed: error => console.warn("idle: cannot write", root.swaylockPath + ":", FileViewError.toString(error))
    }

    // After the last of several quick changes; only when the text differs.
    Timer {
        id: writeSwaylock
        interval: 300
        onTriggered: {
            if (root.swaylockChecked && !root.lockManagedElsewhere && swaylockFile.text() !== root.swaylockText)
                makeSwaylockDir.running = true;
        }
    }

    Process {
        id: makeSwaylockDir
        command: ["install", "-d", root.configHome + "/swaylock"]
        onExited: code => {
            if (code === 0)
                swaylockFile.setText(root.swaylockText);
            else
                console.warn("idle: cannot create", root.configHome + "/swaylock");
        }
    }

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
