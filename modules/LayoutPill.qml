// Keyboard layout as a small pill ("EN"); click switches to the next layout.
// The click area spans the bar's full height.
import QtQuick
import QtQuick.Layouts
import qs
import qs.components
import qs.services as Services

MouseArea {
    id: root

    implicitWidth: label.implicitWidth + 16
    implicitHeight: Theme.barHeight
    Layout.alignment: Qt.AlignVCenter
    hoverEnabled: true
    onClicked: Services.Niri.action(["switch-layout", "next"])
    Accessible.role: Accessible.Button
    Accessible.name: "Keyboard layout"
    Accessible.description: Services.Niri.keyboardLayout
    Accessible.onPressAction: Services.Niri.action(["switch-layout", "next"])

    Rectangle {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        height: Theme.px(26)
        radius: Theme.px(6)
        color: root.pressed ? Theme.pressed : root.containsMouse ? Theme.hover : "transparent"
        border.width: 1
        border.color: Theme.divider
    }

    UiText {
        id: label
        anchors.centerIn: parent
        text: Services.Xkb.shortName(Services.Niri.keyboardLayout).toUpperCase()
        font.pixelSize: Theme.barSmallFontSize
        font.weight: Font.Bold
        font.letterSpacing: 0.5
    }
}
