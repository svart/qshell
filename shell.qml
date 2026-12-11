//@ pragma IconTheme Adwaita
// IconTheme: same theme as GTK (org.gnome.desktop.interface icon-theme), so
// tray icons such as fcitx5's input-keyboard-symbolic resolve as in waybar.
// Entry point: the bar and other desktop surfaces.
pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.components
import qs.modules
import qs.services as Services

ShellRoot {
    // Singletons are created on first use; the settings window's IPC
    // handler must exist from the start.
    readonly property bool settingsOpen: SettingsWindow.open
    // Idle setup (Features.qml: off with QSHELL_IDLE=0).
    readonly property bool idleSetup: Features.idle && Services.Idle.swayidleChecked
    // Generated niri include for the switcher and the Open floating rules.
    readonly property bool niriConfig: (Features.niriTheme || Features.windowPlacement) && Services.NiriTheme.checked
    readonly property bool windowPlacement: Features.windowPlacement && Config.ready
        && Config.values.windowPlacement.apps.length > 0 && Services.WindowPlacement.ready
    // Media IPC (media keys, headphone buttons): the Control Center that
    // also uses Media is created only when opened.
    readonly property bool mediaIpc: Services.Media.players.length >= 0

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

    // Launcher (Features.qml: off with QSHELL_LAUNCHER=0).
    LazyLoader {
        active: Features.launcher

        Launcher {}
    }

    Variants {
        model: Config.ready ? Services.BarDisplays.barScreens : []

        Bar {
            required property var modelData

            screen: modelData
        }
    }

    Variants {
        model: Services.BarDisplays.identifying ? Quickshell.screens : []

        PanelWindow {
            id: identifier
            required property ShellScreen modelData

            screen: modelData
            anchors.top: true
            anchors.left: true
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.namespace: "qshell-monitor-identifier"
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
            mask: Region {}
            color: "transparent"
            implicitWidth: label.implicitWidth + 2 * Theme.notificationPadding
            implicitHeight: label.implicitHeight + 2 * Theme.notificationPadding

            FontMetrics {
                id: metrics
                font.family: Theme.uiFontFamily
                font.bold: true
                font.pixelSize: Theme.monitorIdentifierMeasurementSize
            }

            Rectangle {
                anchors.fill: parent
                color: Theme.settingsBackground
                radius: Theme.notificationRadius

                UiText {
                    id: label
                    anchors.centerIn: parent
                    text: identifier.modelData.name
                    font.bold: true
                    font.pixelSize: Math.max(1, Math.round(metrics.font.pixelSize
                        * identifier.modelData.width * Theme.monitorIdentifierWidthFraction
                        / Math.max(1, metrics.tightBoundingRect(text).width)))
                }
            }
        }
    }
}
