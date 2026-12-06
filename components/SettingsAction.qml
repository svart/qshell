// A keyboard-accessible action with the settings window's button styling.
import QtQuick
import QtQuick.Controls as Controls
import qs

Controls.Button {
    id: root

    property bool primary: false
    property bool quiet: false
    property color foreground: primary ? Theme.accentText : Theme.text

    implicitHeight: Theme.px(36)
    padding: Theme.px(12)
    hoverEnabled: true

    contentItem: UiText {
        text: root.text
        font.pixelSize: Theme.settingsButtonTextSize
        font.weight: Font.DemiBold
        color: root.foreground
        opacity: root.enabled ? 1 : Theme.settingsDisabledOpacity
        horizontalAlignment: Text.AlignHCenter
        elide: Text.ElideRight
    }

    background: Rectangle {
        radius: Theme.px(8)
        border.width: root.activeFocus || (!root.quiet && !root.primary) ? 1 : 0
        border.color: root.activeFocus ? Theme.accentOutline : Theme.groupBorder
        color: root.primary ? Theme.accent : root.down ? Theme.pressed : root.hovered ? Theme.hover : root.quiet ? "transparent" : Theme.tile
        opacity: !root.enabled && root.primary ? Theme.settingsDisabledOpacity : 1
    }
}
