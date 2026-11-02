// Keyboard layout as a small pill ("EN"); click switches to the next layout.
import QtQuick
import QtQuick.Layouts
import qs
import qs.components
import qs.services as Services

MouseArea {
    id: root

    implicitWidth: label.implicitWidth + 16
    implicitHeight: 26
    Layout.alignment: Qt.AlignVCenter
    hoverEnabled: true
    onClicked: Services.Niri.action(["switch-layout", "next"])

    Rectangle {
        anchors.fill: parent
        radius: 6
        color: root.pressed ? Theme.pressed : root.containsMouse ? Theme.hover : "transparent"
        border.width: 1
        border.color: Theme.divider
    }

    UiText {
        id: label
        anchors.centerIn: parent
        text: Services.Xkb.shortName(Services.Niri.keyboardLayout).toUpperCase()
        font.pixelSize: Theme.bar2SmallFontSize
        font.weight: Font.Bold
        font.letterSpacing: 0.5
    }
}
