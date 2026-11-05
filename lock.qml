// Lock screen: a separate Quickshell instance (`qs -p <repo>/lock.qml`),
// started by qshell-lock.service. Apart from the bar, so a bar crash never
// touches the lock; if this process dies while locked, the unit's
// OnFailure starts swaylock, and niri keeps the session locked meanwhile.
// Unlocks and exits after a correct password (services/Auth.qml).
pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import qs.modules
import qs.services as Services

ShellRoot {
    // An edit in the repo must not reload a locked screen.
    settings.watchFiles: false

    WlSessionLock {
        id: lock

        locked: true
        // qshell-lock.service waits for this file: the lock is in place.
        onSecureChanged: {
            if (secure)
                secureMark.setText("1\n");
        }

        WlSessionLockSurface {
            color: "black"

            LockView {
                anchors.fill: parent
            }
        }
    }

    FileView {
        id: secureMark
        path: Quickshell.env("XDG_RUNTIME_DIR") + "/qshell-lock.secure"
        printErrors: false
    }

    Connections {
        target: Services.Auth

        function onSucceeded() {
            lock.locked = false;
            quitTimer.start();
        }
    }

    // Lets the unlock reach the compositor before the process exits.
    Timer {
        id: quitTimer
        interval: 200
        onTriggered: Qt.quit()
    }
}
