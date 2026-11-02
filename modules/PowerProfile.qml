// Power profile icon, colored per profile (was waybar custom/powerprofile).
import QtQuick
import qs
import qs.components
import qs.services as Services

BarText {
    id: root

    readonly property string profile: Services.PowerProfile.profile

    text: Theme.powerProfileIcons[profile] ?? "?"
    color: Theme.powerProfileColors[profile] ?? Theme.foreground

    HoverHandler {
        id: hover
    }

    Tooltip {
        target: root
        hovered: hover.hovered && root.profile !== ""

        ThemedText {
            text: "Power profile: " + root.profile
        }
    }
}
