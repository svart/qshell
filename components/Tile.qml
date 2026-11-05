// A control-center tile: a round icon (accent when on) with a title and a
// subtitle, side by side or (compact) stacked. Clicking the icon emits
// toggled(); clicking the rest emits clicked() (open details, or toggle
// for tiles without details).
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
    // Narrow form for three tiles in a row: the icon on top, the title and
    // subtitle centered under it.
    property bool compact: false
    signal toggled

    implicitHeight: compact ? 88 : 62
    hoverEnabled: true

    // The round icon; a click on it toggles.
    component IconButton: MouseArea {
        id: iconArea

        property string iconName: ""
        property bool isOn: false

        implicitWidth: 36
        implicitHeight: 36
        hoverEnabled: true

        Rectangle {
            anchors.fill: parent
            radius: width / 2
            color: iconArea.isOn ? Theme.accent : iconArea.containsMouse ? Theme.pressed : Theme.hover
        }

        Icon {
            anchors.centerIn: parent
            name: iconArea.iconName
            size: 18
            color: iconArea.isOn ? Theme.accentText : Theme.text
        }
    }

    Rectangle {
        anchors.fill: parent
        radius: 14
        color: root.pressed ? Theme.pressed : root.containsMouse ? Theme.hover : Theme.tile
    }

    RowLayout {
        visible: !root.compact
        anchors.fill: parent
        anchors.leftMargin: 12
        anchors.rightMargin: 10
        spacing: 10

        IconButton {
            iconName: root.icon
            isOn: root.on
            onClicked: root.toggled()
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

    ColumnLayout {
        visible: root.compact
        anchors.centerIn: parent
        width: parent.width - 16
        spacing: 3

        IconButton {
            Layout.alignment: Qt.AlignHCenter
            Layout.bottomMargin: 2
            iconName: root.icon
            isOn: root.on
            onClicked: root.toggled()
        }

        UiText {
            Layout.fillWidth: true
            horizontalAlignment: Text.AlignHCenter
            text: root.title
            font.pixelSize: Theme.panelTextSize
            font.weight: Font.DemiBold
            elide: Text.ElideRight
        }

        UiText {
            Layout.fillWidth: true
            horizontalAlignment: Text.AlignHCenter
            text: root.subtitle
            color: Theme.textSecondary
            font.pixelSize: Theme.panelSmallSize
            elide: Text.ElideRight
        }
    }
}
