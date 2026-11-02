// The "|" between right-side modules, like waybar's custom/separator.
import QtQuick
import QtQuick.Layouts
import qs

Text {
    text: "|"
    color: Theme.foreground
    font.family: Theme.fontFamily
    font.pixelSize: Theme.fontPixelSize
    verticalAlignment: Text.AlignVCenter
    Layout.fillHeight: true
}
