// An on/off switch (accent when on). Emits toggled(); the owner flips state.
import QtQuick
import qs

Rectangle {
    id: root

    property bool checked: false
    signal toggled

    implicitWidth: 42
    implicitHeight: 24
    radius: height / 2
    color: checked ? Theme.accent : Theme.pressed

    Rectangle {
        x: root.checked ? root.width - width - 2 : 2
        y: 2
        width: root.height - 4
        height: width
        radius: width / 2
        color: "white"

        Behavior on x {
            NumberAnimation {
                duration: 120
            }
        }
    }

    MouseArea {
        anchors.fill: parent
        onClicked: root.toggled()
    }
}
