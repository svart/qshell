// Keyboard layout like waybar's niri/language with "{shortDescription}":
// "en", "ru". No tooltip or click action, as in waybar.
import QtQuick
import QtQuick.Layouts
import qs
import qs.components
import qs.services as Services

BarText {
    text: Services.Xkb.shortName(Services.Niri.keyboardLayout)
    horizontalAlignment: Text.AlignHCenter
    // waybar style.css: #language { min-width: 35px } (content box, padding added).
    Layout.minimumWidth: Theme.languageMinWidth + 2 * Theme.modulePadding
}
