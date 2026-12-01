// Wallpaper image path: Theme.wallpaper, or the one last set over IPC
// (saved in $XDG_STATE_HOME/qshell/wallpaper.json).
//   qs -c qshell ipc call wallpaper set ~/Pictures/walls/x.jpg
//   qs -c qshell ipc call wallpaper get
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs
import "../lib/wallpaper.js" as WallpaperLib

Singleton {
    id: root

    readonly property string home: Quickshell.env("HOME")
    readonly property string stateDir: (Quickshell.env("XDG_STATE_HOME") || home + "/.local/state") + "/qshell"
    // Set over IPC and saved; "" = Theme.wallpaper.
    property string chosen: ""
    readonly property string path: chosen || WallpaperLib.expandPath(Theme.wallpaper, home)
    readonly property string cacheHome: Quickshell.env("XDG_CACHE_HOME") || home + "/.cache"

    // Image sources to try for a picture's thumbnail, best first: the file
    // manager's cached thumbnails (they may be missing), then the picture.
    function thumbnailSources(path) {
        return WallpaperLib.thumbnails(path, cacheHome).concat([WallpaperLib.fileUri(path)]);
    }

    // Where the wallpapers to choose from are: the default's folder.
    readonly property string folder: WallpaperLib.folderOf(WallpaperLib.expandPath(Theme.wallpaper, home))
    property string pending: ""

    function set(input) {
        const p = WallpaperLib.expandPath(input, home);
        if (p === "")
            return "not an absolute path: " + input;
        pending = p;
        // Only readable files; the state folder may not exist yet. The
        // check is asynchronous: a missing file is only logged.
        check.exec(["sh", "-c", 'test -r "$1" && install -d -m 700 "$2"', "sh", p, stateDir]);
        return "setting " + p + " (unreadable files are ignored, see the log)";
    }

    FileView {
        id: state
        path: root.stateDir + "/wallpaper.json"
        printErrors: false
        atomicWrites: true
        onLoaded: root.chosen = WallpaperLib.parseState(text())
    }

    Process {
        id: check
        onExited: code => {
            if (code !== 0) {
                console.warn("wallpaper: cannot read", root.pending);
                return;
            }
            root.chosen = root.pending;
            if (Config.values.wallpaper.earth)
                Config.set("wallpaper.earth", false);
            state.setText(WallpaperLib.serializeState(root.pending));
        }
    }

    IpcHandler {
        target: "wallpaper"

        function set(path: string): string {
            return root.set(path);
        }

        function get(): string {
            return root.path;
        }
    }
}
