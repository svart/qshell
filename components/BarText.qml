// A text label styled like a waybar module (padding, margin, full bar height).
import QtQuick
import QtQuick.Layouts
import qs

ThemedText {
    verticalAlignment: Text.AlignVCenter
    leftPadding: Theme.modulePadding
    rightPadding: Theme.modulePadding
    Layout.leftMargin: Theme.moduleMargin
    Layout.rightMargin: Theme.moduleMargin
    Layout.fillHeight: true
}
