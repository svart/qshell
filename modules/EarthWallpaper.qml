import QtQuick
import qs
import qs.components
import qs.services as Services

Rectangle {
    id: root

    property bool showDetails: true
    color: Theme.earthBackground

    Item {
        id: map

        anchors.centerIn: parent
        width: Math.min(root.width, root.height * 2)
        height: width / 2

        Image {
            anchors.fill: parent
            source: "../assets/earth/blue-marble.jpg"
            asynchronous: true
            smooth: true
        }

        ShaderEffect {
            readonly property var sun: Services.Solar.sun
            readonly property real sunLatitude: sun ? sun.latitude * Math.PI / 180 : 0
            readonly property real sunLongitude: sun ? sun.longitude * Math.PI / 180 : 0
            readonly property color shadeColor: Theme.earthShade

            anchors.fill: parent
            fragmentShader: "../assets/earth/shade.frag.qsb"
        }

        Rectangle {
            visible: root.showDetails && Services.Solar.hasLocation
            width: Theme.earthPinSize
            height: width
            radius: width / 2
            color: Theme.earthPin
            border.color: Theme.earthBackground
            border.width: 2
            x: Math.max(0, Math.min(map.width - width, map.width * (Services.Solar.settings.longitude + 180) / 360 - width / 2))
            y: Math.max(0, Math.min(map.height - height, map.height * (90 - Services.Solar.settings.latitude) / 180 - height / 2))
        }
    }

    Rectangle {
        visible: root.showDetails && Services.Solar.hasLocation
        anchors.left: parent.left
        anchors.bottom: parent.bottom
        anchors.margins: Theme.earthLabelMargin
        width: times.implicitWidth + 2 * Theme.earthLabelMargin
        height: times.implicitHeight + Theme.earthLabelMargin
        color: Theme.earthLabelFill
        radius: height / 2

        UiText {
            id: times

            anchors.centerIn: parent
            color: Theme.earthLabel
            text: Services.Solar.times
        }
    }
}
