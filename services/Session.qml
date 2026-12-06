// Session actions for the control center. Lock runs the same command as
// swayidle and the niri bind (Super+Alt+L): qshell's lock screen, swaylock
// if it cannot start (lib/idle.js lockCommand). The rest go through
// systemd-logind.
pragma Singleton
import QtQuick
import Quickshell
import "../lib/idle.js" as IdleLib

Singleton {
    function lock() {
        Quickshell.execDetached(["sh", "-c", IdleLib.lockCommand()]);
    }

    function suspend() {
        Quickshell.execDetached(["sh", "-c", IdleLib.suspendCommand()]);
    }

    function reboot() {
        Quickshell.execDetached(["systemctl", "reboot"]);
    }

    function poweroff() {
        Quickshell.execDetached(["systemctl", "poweroff"]);
    }
}
