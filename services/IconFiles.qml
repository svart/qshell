// App icon files for picking by quality (lib/icons.js): one `find` over the
// icon themes (every context, symbolic icons left out) and
// /usr/share/pixmaps. Refresh the index when desktop entries change so
// app icons can update even when Qt's theme lookup has cached a miss.
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "../lib/apps.js" as AppsLib
import "../lib/icons.js" as IconsLib

Singleton {
    id: root

    // The shell's icon theme (`IconTheme` pragma in shell.qml), then the
    // fallback theme every app installs into.
    readonly property var themes: ["Adwaita", "hicolor"]
    // Icon name → candidate files (lib/icons.js indexIcons).
    property var index: ({})

    function desktopEntry(appId) {
        // The lookup itself gives QML no change signal.
        if (DesktopEntries.applications.values.length === 0)
            return null;
        return DesktopEntries.heuristicLookup(appId);
    }

    function source(icon, devicePixels) {
        const file = IconsLib.bestIcon(index[icon], devicePixels, themes);
        return file !== "" ? IconsLib.fileUrl(file) : AppsLib.iconSource(icon) || Quickshell.iconPath(icon, "application-x-executable");
    }

    function rescan() {
        if (scan.running)
            pending = true;
        else
            scan.running = true;
    }

    property bool pending: false

    Component.onCompleted: refresh.restart()

    Connections {
        target: DesktopEntries.applications

        function onValuesChanged() {
            refresh.restart();
        }
    }

    Timer {
        id: refresh

        interval: 100
        onTriggered: root.rescan()
    }

    Process {
        id: scan

        // Folders come in as arguments, never in the script text.
        command: ["sh", "-c", 'for d in "$@"; do [ -d "$d" ] && find -L "$d" -type f \\( -name "*.svg" -o -name "*.png" \\) ! -name "*-symbolic.*"; done; find -L /usr/share/pixmaps -maxdepth 1 -type f \\( -name "*.svg" -o -name "*.png" \\); exit 0', "sh"].concat(IconsLib.themeDirs(Quickshell.env("XDG_DATA_HOME") || Quickshell.env("HOME") + "/.local/share", Quickshell.env("XDG_DATA_DIRS"), root.themes))
        stdout: StdioCollector {
            onStreamFinished: root.index = IconsLib.indexIcons(text)
        }
        onExited: {
            if (root.pending) {
                root.pending = false;
                running = true;
            }
        }
    }
}
