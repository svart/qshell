// A clickable element of the bar: its content in a row, a rounded
// highlight on hover and press (and while `active`, e.g. its dropdown is
// open). Accepts left clicks; set acceptedButtons for more.
import QtQuick
import QtQuick.Layouts
import qs

MouseArea {
    id: root

    default property alias content: row.data
    property real padding: 9
    property alias spacing: row.spacing
    property bool active: false

    implicitWidth: row.implicitWidth + 2 * padding
    implicitHeight: Theme.bar2ButtonHeight
    Layout.alignment: Qt.AlignVCenter
    hoverEnabled: true

    Rectangle {
        anchors.fill: parent
        radius: Theme.bar2ButtonRadius
        color: root.pressed ? Theme.pressed : root.containsMouse || root.active ? Theme.hover : "transparent"
    }

    RowLayout {
        id: row
        anchors.centerIn: parent
        spacing: 6
    }
}
