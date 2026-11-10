// Tracks the one open menu across all bars and screens.
//
// A grabbing popup is only closed by the compositor when the user clicks on
// another client. Clicks on our own bars and wallpaper reach them, so
// Bar.qml reports every press here, Wallpaper.qml calls close(), and opening
// a menu closes the previous one first.
pragma Singleton
import QtQuick
import Quickshell

Singleton {
    id: root

    // The open top-level Menu, or null.
    property var current: null
    // The menu that the current press closed. The press may become a click
    // on the same tray icon, which must not reopen it (click = toggle).
    property var closedByPress: null
    // True while an accessibility press (AT-SPI, no input event) runs.
    property bool viaAccessibility: false

    // Run fn as an accessibility press on a bar item, in the order of a
    // real click: press() first (closes the open menu, so pressing its
    // button again closes it), then fn. A menu fn opens takes no focus
    // grab, since the compositor closes a grabbing popup at once without
    // an input event. Such a menu closes from its button or another menu.
    function accessiblePress(fn) {
        viaAccessibility = true;
        try {
            press();
            fn();
        } finally {
            viaAccessibility = false;
        }
    }

    function close() {
        if (current)
            current.dismiss();
        current = null;
    }

    // Called by Bar.qml for every press on a bar, before the press reaches
    // the module under the pointer.
    function press() {
        closedByPress = current;
        close();
    }

    // Open a menu from a click handler, or close it if this click's press
    // just closed it.
    function toggle(menu) {
        if (closedByPress === menu) {
            closedByPress = null;
            return;
        }
        close();
        current = menu;
        menu.grabFocus = !viaAccessibility;
        menu.visible = true;
    }

    // Menu.qml calls this when a menu hides for any reason (item chosen,
    // Escape, compositor closed it after a click on another client).
    function hidden(menu) {
        if (current === menu)
            current = null;
    }
}
