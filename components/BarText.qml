// A text label styled like a waybar module (font, color, padding, margin).
import QtQuick
import QtQuick.Layouts
import qs

Text {
    color: Theme.foreground
    font.family: Theme.fontFamily
    font.pixelSize: Theme.fontPixelSize
    verticalAlignment: Text.AlignVCenter
    leftPadding: Theme.modulePadding
    rightPadding: Theme.modulePadding
    Layout.leftMargin: Theme.moduleMargin
    Layout.rightMargin: Theme.moduleMargin
    Layout.fillHeight: true
}
