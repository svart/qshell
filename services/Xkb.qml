// Short layout names ("en", "ru") from the XKB registry, read once.
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "../lib/xkb.js" as XkbLib

Singleton {
    id: root

    property var shortNames: ({})

    function shortName(description) {
        return XkbLib.shortName(shortNames, description);
    }

    FileView {
        path: "/usr/share/X11/xkb/rules/evdev.xml"
        onLoaded: root.shortNames = XkbLib.shortNames(text())
    }
}
