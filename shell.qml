//@ pragma IconTheme Adwaita
// IconTheme: same theme as GTK (org.gnome.desktop.interface icon-theme), so
// tray icons such as fcitx5's input-keyboard-symbolic resolve as in waybar.
// Entry point: one bar per screen.
pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import qs.modules

ShellRoot {
    // Notifications (Features.qml: off with QSHELL_NOTIFICATIONS=0).
    LazyLoader {
        active: Features.notifications

        Scope {
            NotificationPopups {}
            NotificationCenter {}
        }
    }

    // Wallpaper (Features.qml: off with QSHELL_WALLPAPER=0).
    LazyLoader {
        active: Features.wallpaper

        Wallpaper {}
    }

    // Volume/brightness/microphone OSD (Features.qml: off with QSHELL_OSD=0).
    LazyLoader {
        active: Features.osd

        Osd {}
    }

    // Polkit authentication agent (Features.qml: off with QSHELL_POLKIT=0).
    LazyLoader {
        active: Features.polkit

        PolkitDialog {}
    }

    // One bar per screen: the v3 bar with QSHELL_NEWBAR=1 (Features.qml).
    Variants {
        model: Quickshell.screens

        Scope {
            id: perScreen

            required property var modelData

            LazyLoader {
                active: !Features.newBar

                Bar {
                    screen: perScreen.modelData
                }
            }

            LazyLoader {
                active: Features.newBar

                NewBar {
                    screen: perScreen.modelData
                }
            }
        }
    }
}
