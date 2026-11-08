// App icon files for picking by quality (lib/icons.js): one `find` over the
// icon themes (every context, symbolic icons left out) and
// /usr/share/pixmaps (about 750 files, ~20 ms here) on each rescan(); the launcher's apps provider calls it
// whenever the app list changes, the first time at start. Users pick a
// file with IconsLib.bestIcon(index[name], devicePixels, themes).
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "../lib/icons.js" as IconsLib

Singleton {
    id: root

    // The shell's icon theme (`IconTheme` pragma in shell.qml), then the
    // fallback theme every app installs into.
    readonly property var themes: ["Adwaita", "hicolor"]
    // Icon name → candidate files (lib/icons.js indexIcons).
    property var index: ({})

    // Again after apps are installed or removed (new icons).
    function rescan() {
        if (scan.running)
            pending = true;
        else
            scan.running = true;
    }

    property bool pending: false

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
