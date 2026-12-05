// On-screen display for volume, screen brightness and microphone mute, in
// the top right corner (state and change detection: services/Osd.qml).
// Never takes clicks or keyboard.
pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Widgets
import qs
import qs.components
import qs.services as Services
import "../lib/osd.js" as Osd

FocusedPanelWindow {
    id: root

    readonly property string kind: Services.Osd.kind
    readonly property int percent: kind === "brightness" ? Services.Backlight.percent : Services.Audio.volume
    readonly property bool muted: kind === "volume" && Services.Audio.muted
    readonly property string icon: kind === "brightness" ? "display-brightness" : kind === "mic" ? Osd.micIcon(Services.Audio.sourceMuted) : Osd.volumeIcon(percent, Services.Audio.muted)

    // The focused screen when it appears (FocusedPanelWindow).
    visible: card.opacity > 0
    anchors {
        top: true
        right: true
    }
    // The linter cannot resolve Margins (see NotificationPopups.qml).
    // qmllint disable missing-property
    margins {
        top: Theme.notificationMargin
        right: Theme.notificationMargin
    }
    // qmllint enable missing-property
    exclusiveZone: 0
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "qshell-osd"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    color: "transparent"
    implicitWidth: Theme.osdWidth
    implicitHeight: Theme.osdHeight
    // Click-through: an empty input region.
    mask: Region {}
    BackgroundEffect.blurRegion: Region {
        item: card
        radius: Theme.osdHeight / 2
    }

    Rectangle {
        id: card

        anchors.fill: parent
        radius: height / 2
        color: Theme.notificationBackground
        border.width: 1
        border.color: Theme.notificationBorder
        opacity: Services.Osd.shown ? 1 : 0

        Behavior on opacity {
            NumberAnimation {
                duration: Theme.osdFade
            }
        }

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: Theme.px(18)
            anchors.rightMargin: Theme.px(18)
            spacing: Theme.px(12)

            IconImage {
                implicitSize: Theme.osdIconSize
                source: Quickshell.iconPath(root.icon + "-symbolic", true)
                // Symbolic icons in the text color, as GTK draws them.
                layer.enabled: true
                layer.effect: MultiEffect {
                    brightness: Theme.dark ? 1.0 : 0.0
                    colorization: 1.0
                    colorizationColor: Theme.notificationText
                }
            }

            // Level bar (volume, brightness).
            Rectangle {
                visible: root.kind !== "mic"
                Layout.fillWidth: true
                implicitHeight: Theme.px(6)
                radius: Theme.px(3)
                color: Theme.notificationButton

                Rectangle {
                    width: parent.width * (root.muted ? 0 : Osd.fraction(root.percent))
                    height: parent.height
                    radius: parent.radius
                    color: Theme.notificationText

                    Behavior on width {
                        NumberAnimation {
                            duration: 80
                        }
                    }
                }
            }

            Text {
                visible: root.kind === "mic"
                Layout.fillWidth: true
                text: Services.Audio.sourceMuted ? "Microphone off" : "Microphone on"
                color: Theme.notificationText
                font.family: Theme.uiFontFamily
                font.pixelSize: Theme.notificationSummarySize
                font.weight: Font.Medium
            }

            Text {
                visible: root.kind !== "mic"
                Layout.preferredWidth: percentMetrics.advanceWidth
                horizontalAlignment: Text.AlignRight
                text: root.muted ? "Muted" : root.percent + "%"
                color: Theme.notificationText
                font.family: Theme.uiFontFamily
                font.pixelSize: Theme.notificationBodySize
                font.weight: Font.Medium
                font.features: ({
                        "tnum": 1
                    })

                TextMetrics {
                    id: percentMetrics
                    font.family: Theme.uiFontFamily
                    font.pixelSize: Theme.notificationBodySize
                    font.weight: Font.Medium
                    text: "Muted"
                }
            }
        }
    }
}
