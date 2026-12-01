import QtQuick
import QtQuick.Shapes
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

        Image {
            id: cloudTexture

            visible: false
            source: Services.EarthClouds.source
            asynchronous: true
            retainWhileLoading: true
            smooth: true
        }

        ShaderEffect {
            readonly property var sun: Services.Solar.sun
            readonly property real sunLatitude: sun ? sun.latitude * Math.PI / 180 : 0
            readonly property real sunLongitude: sun ? sun.longitude * Math.PI / 180 : 0
            readonly property color shadeColor: Theme.earthShade
            readonly property Item clouds: cloudTexture
            readonly property real cloudOpacity: cloudTexture.status === Image.Ready ? Theme.earthCloudOpacity : 0

            anchors.fill: parent
            fragmentShader: "../assets/earth/shade.frag.qsb"
        }

        Shape {
            visible: root.showDetails && Services.Solar.hasLocation
            width: Theme.earthPinWidth
            height: Theme.earthPinHeight
            preferredRendererType: Shape.CurveRenderer
            x: Math.max(0, Math.min(map.width - width, map.width * (Services.Solar.settings.longitude + 180) / 360 - width / 2))
            y: Math.max(0, Math.min(map.height - height, map.height * (90 - Services.Solar.settings.latitude) / 180 - height))

            ShapePath {
                fillColor: Theme.earthPin
                strokeColor: Theme.earthPinEdge
                strokeWidth: 1.5
                joinStyle: ShapePath.RoundJoin
                startX: 12
                startY: 33

                PathCubic {
                    control1X: 10
                    control1Y: 29
                    control2X: 1
                    control2Y: 20
                    x: 1
                    y: 12
                }
                PathCubic {
                    control1X: 1
                    control1Y: 6
                    control2X: 6
                    control2Y: 1
                    x: 12
                    y: 1
                }
                PathCubic {
                    control1X: 18
                    control1Y: 1
                    control2X: 23
                    control2Y: 6
                    x: 23
                    y: 12
                }
                PathCubic {
                    control1X: 23
                    control1Y: 20
                    control2X: 14
                    control2Y: 29
                    x: 12
                    y: 33
                }
            }

            Rectangle {
                x: 8
                y: 8
                width: 8
                height: width
                radius: width / 2
                color: Theme.earthPinCenter
            }
        }
    }

    Rectangle {
        visible: root.showDetails && (Services.Solar.hasLocation || Services.EarthClouds.fresh)
        anchors.left: parent.left
        anchors.bottom: parent.bottom
        anchors.margins: Theme.earthLabelMargin
        width: details.implicitWidth + 2 * Theme.earthLabelMargin
        height: details.implicitHeight + Theme.earthLabelMargin
        color: Theme.earthLabelFill
        radius: height / 2

        Column {
            id: details

            anchors.centerIn: parent
            spacing: 3

            UiText {
                visible: Services.Solar.hasLocation
                color: Theme.earthLabel
                text: Services.Solar.times
            }

            UiText {
                visible: Services.EarthClouds.fresh
                color: Theme.earthLabel
                font.pixelSize: Theme.settingsSmallSize
                text: "Clouds · " + Services.EarthClouds.ageText + " · " + Services.EarthClouds.attribution
            }
        }
    }
}
