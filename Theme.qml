// Every look constant lives here; modules must not hard-code colors, fonts or sizes.
pragma Singleton
import QtQuick
import Quickshell

Singleton {
    // Bar
    readonly property int barHeight: 36
    readonly property color barBackground: Qt.rgba(43 / 255, 48 / 255, 59 / 255, 0.6)

    // Text
    readonly property color foreground: "white"
    readonly property string fontFamily: "JetBrainsMono NF"
    readonly property int fontPixelSize: 18

    // Module spacing: waybar uses padding 0 5px + margin 0 5px per module.
    readonly property int modulePadding: 5
    readonly property int moduleMargin: 5
}
