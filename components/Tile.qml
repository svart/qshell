// A control-center tile: a round icon (accent when on) with a title and a
// subtitle beside it (compact: tighter margins, for three in a row).
// Clicking the icon emits toggled(); clicking the rest emits clicked()
// (open details, or toggle for tiles without details).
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
    // Narrow form for three tiles in a row: tighter margins, short titles.
    property bool compact: false
    signal toggled

    implicitHeight: Theme.px(62)
    hoverEnabled: true
    Accessible.role: Accessible.Button
    Accessible.name: title
    Accessible.description: subtitle
    Accessible.onPressAction: root.clicked(null)

    // The round icon; a click on it toggles.
    component IconButton: MouseArea {
        id: iconArea

        property string iconName: ""
        property bool isOn: false

        implicitWidth: Theme.px(36)
        implicitHeight: Theme.px(36)
        hoverEnabled: true

        Rectangle {
            anchors.fill: parent
            radius: width / 2
            color: iconArea.isOn ? Theme.accent : iconArea.containsMouse ? Theme.pressed : Theme.hover
        }

        Icon {
            anchors.centerIn: parent
            name: iconArea.iconName
            size: Theme.px(18)
            color: iconArea.isOn ? Theme.accentText : Theme.text
        }
    }

    Rectangle {
        anchors.fill: parent
        radius: Theme.px(14)
        color: root.pressed ? Theme.pressed : root.containsMouse ? Theme.hover : Theme.tile
    }

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: root.compact ? 10 : 12
        anchors.rightMargin: root.compact ? 6 : 10
        spacing: root.compact ? 8 : 10

        IconButton {
            iconName: root.icon
            isOn: root.on
            onClicked: root.toggled()
            Accessible.role: Accessible.CheckBox
            Accessible.name: root.title + " on"
            Accessible.checkable: true
            Accessible.checked: root.on
            Accessible.onToggleAction: root.toggled()
            Accessible.onPressAction: root.toggled()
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
            size: Theme.px(16)
            color: Theme.textSecondary
        }
    }
}
