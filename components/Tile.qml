// A control-center tile: a round icon (accent when on) with a title and a
// subtitle. Clicking the icon emits toggled(); clicking the rest emits
// clicked() (open details, or toggle for tiles without details).
import QtQuick
import QtQuick.Layouts
import qs

MouseArea {
    id: root

    property string icon: ""
    property string title: ""
    property string subtitle: ""
    property bool on: false
    property bool chevron: false
    signal toggled

    implicitHeight: 62
    hoverEnabled: true

    Rectangle {
        anchors.fill: parent
        radius: 14
        color: root.pressed ? Theme.pressed : root.containsMouse ? Theme.hover : Theme.tile
    }

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: 12
        anchors.rightMargin: 10
        spacing: 10

        MouseArea {
            id: iconArea
            implicitWidth: 36
            implicitHeight: 36
            hoverEnabled: true
            onClicked: root.toggled()

            Rectangle {
                anchors.fill: parent
                radius: width / 2
                color: root.on ? Theme.accent : iconArea.containsMouse ? Theme.pressed : Theme.hover
            }

            Icon {
                anchors.centerIn: parent
                name: root.icon
                size: 18
                color: root.on ? Theme.accentText : Theme.text
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 1

            UiText {
                Layout.fillWidth: true
                text: root.title
                font.pixelSize: Theme.panelTextSize
                font.weight: Font.DemiBold
                elide: Text.ElideRight
            }

            UiText {
                Layout.fillWidth: true
                text: root.subtitle
                color: Theme.textSecondary
                font.pixelSize: Theme.panelSmallSize
                elide: Text.ElideRight
            }
        }

        Icon {
            visible: root.chevron
            name: "chevron-right"
            size: 16
            color: Theme.textSecondary
        }
    }
}
