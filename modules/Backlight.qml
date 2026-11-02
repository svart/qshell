// Backlight like waybar's: level icon and percent; tooltip repeats the
// label (waybar default); scroll changes brightness by 1%.
import QtQuick
import qs
import qs.components
import qs.services as Services
import "../lib/format.js" as Format
import "../lib/scroll.js" as Scroll

BarText {
    id: root

    property int scrollRest: 0

    visible: Services.Backlight.ready
    text: Format.render(Theme.backlightFormat, {
        icon: Format.levelIcon(Services.Backlight.percent, Theme.backlightIcons),
        percent: Services.Backlight.percent
    })

    MouseArea {
        id: area
        anchors.fill: parent
        acceptedButtons: Qt.NoButton
        hoverEnabled: true
        onWheel: wheel => {
            const r = Scroll.steps(root.scrollRest, wheel.angleDelta.y);
            root.scrollRest = r.rest;
            Services.Backlight.scroll(r.steps);
        }
    }

    Tooltip {
        target: root
        hovered: area.containsMouse

        ThemedText {
            text: root.text
        }
    }
}
