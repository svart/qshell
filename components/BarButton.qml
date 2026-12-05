// A clickable element of the bar: its content in a row, a rounded pill
// highlight on hover and press (and while `active`, e.g. the notification
// center is open). While `open` (its hanging dropdown is shown) the bar
// draws the dropdown's tab under it instead (components/DropdownTab.qml).
// The click area spans the bar's full height, the pill only
// barButtonHeight: a click at the very top or bottom edge still counts.
// Accepts left clicks; set acceptedButtons for more. For accessibility
// (AT-SPI) it is a button named accessibleName; its press action emits
// clicked(null): handlers that read the mouse treat null as a left click.
import QtQuick
import QtQuick.Layouts
import qs

MouseArea {
    id: root

    default property alias content: row.data
    property real padding: Theme.px(9)
    property alias spacing: row.spacing
    property bool active: false
    property bool open: false
    property string accessibleName: ""

    implicitWidth: row.implicitWidth + 2 * padding
    implicitHeight: Theme.barHeight
    Layout.alignment: Qt.AlignVCenter
    hoverEnabled: true
    Accessible.role: Accessible.Button
    Accessible.name: accessibleName
    Accessible.onPressAction: Menus.accessiblePress(() => root.clicked(null))

    Rectangle {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        height: Theme.barButtonHeight
        radius: Theme.barButtonRadius
        visible: !root.open
        color: root.pressed ? Theme.pressed : root.containsMouse || root.active ? Theme.hover : "transparent"
    }

    RowLayout {
        id: row
        anchors.centerIn: parent
        spacing: Theme.px(6)
    }
}
