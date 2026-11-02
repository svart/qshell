//@ pragma IconTheme Adwaita
// IconTheme: same theme as GTK (org.gnome.desktop.interface icon-theme), so
// tray icons such as fcitx5's input-keyboard-symbolic resolve as in waybar.
// Entry point: one bar per screen.
import QtQuick
import Quickshell
import qs.modules

ShellRoot {
    // Notifications are in development (Features.qml): off in the installed
    // service, which keeps mako until the cutover.
    LazyLoader {
        active: Features.notifications

        Scope {
            NotificationPopups {}
            NotificationCenter {}
        }
    }

    Variants {
        model: Quickshell.screens

        Bar {
            required property var modelData
            screen: modelData
        }
    }
}
