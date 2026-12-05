// Header of a control-center sub-page: back arrow, title, optional item
// on the right (e.g. a switch) as children.
import QtQuick
import QtQuick.Layouts
import qs

RowLayout {
    id: root

    property string title: ""
    default property alias trailing: right.data
    signal back

    Layout.fillWidth: true
    spacing: Theme.px(8)

    MouseArea {
        id: backArea
        implicitWidth: Theme.px(30)
        implicitHeight: Theme.px(30)
        hoverEnabled: true
        onClicked: root.back()
        Accessible.role: Accessible.Button
        Accessible.name: "Back"
        Accessible.onPressAction: root.back()

        Rectangle {
            anchors.fill: parent
            radius: Theme.px(8)
            color: backArea.pressed ? Theme.pressed : backArea.containsMouse ? Theme.hover : Theme.tile
        }

        Icon {
            anchors.centerIn: parent
            name: "chevron-left"
            size: Theme.px(16)
            strokeWidth: 2.4
        }
    }

    UiText {
        Layout.fillWidth: true
        text: root.title
        font.pixelSize: Theme.panelTitleSize
        font.weight: Font.Bold
    }

    RowLayout {
        id: right
    }
}
