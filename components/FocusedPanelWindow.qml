// A PanelWindow that appears on the screen niri has focused and stays
// there while it shows: notification popups, the notification center, the
// OSD, the polkit dialog. While hidden it follows the focus (no surface
// exists then, so the move costs nothing).
import Quickshell
import qs.services as Services

PanelWindow {
    id: root

    // The screen taken when the window became visible; null while hidden.
    property ShellScreen shownOn: null

    screen: visible && shownOn !== null ? shownOn : Services.Niri.focusedScreen
    onVisibleChanged: shownOn = visible ? screen : null
}
