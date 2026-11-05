// Session actions for the control center. Lock is plain `swaylock -f`, as
// in the niri bind (Super+Alt+L) and swayidle: the options come from
// ~/.config/swaylock/config (services/Idle.qml). The rest go through
// systemd-logind.
pragma Singleton
import QtQuick
import Quickshell

Singleton {
    function lock() {
        Quickshell.execDetached(["swaylock", "-f"]);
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
