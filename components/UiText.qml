// Text in the UI font (bar, dropdowns). `tabular` lines digits up.
import QtQuick
import qs

Text {
    property bool tabular: false

    color: Theme.text
    font.family: Theme.uiFontFamily
    font.pixelSize: Theme.bar2FontSize
    font.features: tabular ? {
        "tnum": 1
    } : {}
    textFormat: Text.PlainText
    verticalAlignment: Text.AlignVCenter
}
