// An on/off switch (accent when on). Emits toggled(); the owner flips state.
// For accessibility a check box named accessibleName.
import QtQuick
import qs

Rectangle {
    id: root

    property bool checked: false
    property string accessibleName: ""
    signal toggled

    implicitWidth: Theme.px(42)
    implicitHeight: Theme.pillControlHeight
    radius: height / 2
    color: checked ? Theme.accent : Theme.pressed
    Accessible.role: Accessible.CheckBox
    Accessible.name: accessibleName
    Accessible.checkable: true
    Accessible.checked: checked
    Accessible.onToggleAction: root.toggled()
    Accessible.onPressAction: root.toggled()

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
