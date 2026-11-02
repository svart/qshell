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

    // Tooltips: GTK3 Adwaita's dark translucent box, square because waybar's
    // style.css sets `* { border-radius: 0 }`. GTK shows tooltips after 500 ms.
    readonly property color tooltipBackground: Qt.rgba(0, 0, 0, 0.8)
    readonly property int tooltipPaddingX: 10
    readonly property int tooltipPaddingY: 6
    readonly property int tooltipDelay: 500

    // Pango <big> scales text by 1.2; waybar's clock tooltip wraps the calendar in it.
    readonly property real bigScale: 1.2

    // Calendar colors from waybar's clock "calendar.format".
    readonly property color calendarToday: "#ff6699"
    readonly property color calendarWeekdays: "#cccc66"
    readonly property color calendarWeeks: "#444444"
}
