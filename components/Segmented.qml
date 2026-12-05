// A segmented control: options [{ key, label, enabled }], one selected.
// For accessibility a group named accessibleName of radio buttons.
pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import qs

Rectangle {
    id: root

    property var options: []
    property string current: ""
    property bool usable: true
    property int fontSize: Theme.panelSmallSize
    property string accessibleName: ""
    signal selected(string key)

    implicitHeight: Theme.px(36)
    radius: Theme.px(10)
    color: Theme.hover
    opacity: usable ? 1 : 0.55
    Accessible.role: Accessible.Grouping
    Accessible.name: accessibleName

    RowLayout {
        anchors.fill: parent
        anchors.margins: Theme.px(3)
        spacing: Theme.px(3)

        Repeater {
            model: root.options

            MouseArea {
                id: segment

                required property var modelData
                readonly property bool isCurrent: modelData.key === root.current
                readonly property bool usable: root.usable && modelData.enabled !== false

                Layout.fillWidth: true
                Layout.fillHeight: true
                hoverEnabled: usable
                enabled: usable
                onClicked: root.selected(modelData.key)
                Accessible.role: Accessible.RadioButton
                Accessible.name: modelData.label
                Accessible.checkable: true
                Accessible.checked: isCurrent
                Accessible.onPressAction: if (usable) root.selected(modelData.key)

                Rectangle {
                    anchors.fill: parent
                    radius: Theme.px(8)
                    color: segment.isCurrent ? (Theme.dark ? Qt.rgba(1, 1, 1, 0.22) : "#ffffff") : segment.containsMouse ? Theme.hover : "transparent"
                }

                UiText {
                    anchors.centerIn: parent
                    text: segment.modelData.label
                    font.pixelSize: root.fontSize
                    font.weight: segment.isCurrent ? Font.DemiBold : Font.Medium
                    color: segment.modelData.enabled === false ? Theme.textFaint : Theme.text
                }
            }
        }
    }
}
