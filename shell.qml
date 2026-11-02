//@ pragma IconTheme Adwaita
// IconTheme: same theme as GTK (org.gnome.desktop.interface icon-theme), so
// tray icons such as fcitx5's input-keyboard-symbolic resolve as in waybar.
// Entry point: one bar per screen.
import QtQuick
import Quickshell
import qs.modules

ShellRoot {
    // Notifications are in development: only with QSHELL_NOTIFICATIONS=1
    // (make run-notifications), so the installed service keeps mako.
    LazyLoader {
        active: Quickshell.env("QSHELL_NOTIFICATIONS") === "1"

        NotificationPopups {}
    }

    Variants {
        model: Quickshell.screens

        Bar {
            required property var modelData
            screen: modelData
        }
    }
}
