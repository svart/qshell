// Battery outline with a fill for the level (0-100); red at 10 % or less
// when not charging, a bolt while charging. `size` is the body height.
import QtQuick
import qs

Item {
    id: root

    property real size: Theme.px(12)
    property int level: 0
    property bool charging: false
    property color color: Theme.text
    property color fillColor: !charging && level <= 10 ? Theme.critical : color

    implicitWidth: body.width + 1 + nub.width
    implicitHeight: size + 2

    Rectangle {
        id: body
        width: Math.round(root.size * 1.75)
        height: root.size
        anchors.verticalCenter: parent.verticalCenter
        radius: root.size / 4
        color: "transparent"
        border.width: Math.max(1.5, root.size / 8)
        border.color: root.color

        Rectangle {
            readonly property real inset: parent.border.width + 1.2
            x: inset
            y: inset
            height: parent.height - 2 * inset
            width: Math.max(1.5, (parent.width - 2 * inset) * Math.min(100, root.level) / 100)
            radius: root.size / 8
            color: root.fillColor
        }
    }

    Rectangle {
        id: nub
        anchors.left: body.right
        anchors.leftMargin: 1
        anchors.verticalCenter: body.verticalCenter
        width: Math.max(1.8, root.size / 6)
        height: root.size / 3
        radius: 1
        color: root.color
    }

    Icon {
        visible: root.charging
        anchors.centerIn: body
        name: "bolt"
        size: root.size * 0.9
        color: Theme.dark ? "#1e1e22" : "#ffffff"
    }
}
