// Session actions for the control center. Lock uses the same command as
// the niri bind (Super+Alt+L); the rest go through systemd-logind.
pragma Singleton
import QtQuick
import Quickshell

Singleton {
    function lock() {
        Quickshell.execDetached(["swaylock", "-f", "-c", "000000"]);
    }

    function suspend() {
        Quickshell.execDetached(["systemctl", "suspend"]);
    }

    function reboot() {
        Quickshell.execDetached(["systemctl", "reboot"]);
    }

    function poweroff() {
        Quickshell.execDetached(["systemctl", "poweroff"]);
    }
}
