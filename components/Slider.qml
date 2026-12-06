// A pill-shaped slider with its icon inside.
// `value` 0-100 comes from the owner; moved(value) on drag, click and
// scroll (2 % per wheel step). For accessibility a slider named
// accessibleName with increase/decrease actions (5 %); its value is read
// only (writing it over AT-SPI would replace the owner's binding).
import QtQuick
import qs
import "../lib/scroll.js" as Scroll

Item {
    id: root

    property real value: 0
    property string icon: ""
    property string accessibleName: ""
    // Read by Qt's accessibility value interface.
    readonly property real minimumValue: 0
    readonly property real maximumValue: 100
    readonly property real stepSize: 5
    signal moved(real value)

    property int scrollRest: 0
    readonly property color fillColor: Theme.dark ? "#ffffff" : Theme.accent

    implicitHeight: Theme.pillControlHeight
    Accessible.role: Accessible.Slider
    Accessible.name: accessibleName
    Accessible.onIncreaseAction: root.moved(Math.min(100, root.value + stepSize))
    Accessible.onDecreaseAction: root.moved(Math.max(0, root.value - stepSize))

    function valueAt(x) {
        return Math.max(0, Math.min(100, x / width * 100));
    }

    Rectangle {
        anchors.fill: parent
        radius: height / 2
        color: Theme.hover
        clip: true

        Rectangle {
            width: Math.max(parent.height, parent.width * Math.min(100, root.value) / 100)
            height: parent.height
            radius: height / 2
            color: root.fillColor
        }

        Icon {
            x: (parent.height - width) / 2
            anchors.verticalCenter: parent.verticalCenter
            name: root.icon
            size: Theme.px(16)
            color: Theme.dark ? "#1e1e22" : "#ffffff"
        }
    }

    MouseArea {
        anchors.fill: parent
        onPressed: mouse => root.moved(root.valueAt(mouse.x))
        onPositionChanged: mouse => {
            if (pressed)
                root.moved(root.valueAt(mouse.x));
        }
        onWheel: wheel => {
            const r = Scroll.steps(root.scrollRest, wheel.angleDelta.y);
            root.scrollRest = r.rest;
            if (r.steps !== 0)
                root.moved(Math.max(0, Math.min(100, root.value - 2 * r.steps)));
        }
    }
}
