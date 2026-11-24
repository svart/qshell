// Writes $XDG_CONFIG_HOME/qshell/niri.kdl (lib/niritheme.js): niri's
// recent-windows switcher (Alt+Tab, Mod+Tab) with its highlight in the
// shell's accent for the current light/dark mode, and the opening rules
// from Window placement settings. The niri config includes
// it (`include optional=true "~/.config/qshell/niri.kdl"`); niri reloads it
// on every change. Written only when the text changes, 300 ms after the
// last change (light/dark arrives a few ms after start). shell.qml creates
// this when either feature is on (`make run` has it off).
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs
import "../lib/niritheme.js" as NiriThemeLib
import "../lib/windowplacement.js" as Placement

Singleton {
    id: root

    readonly property string configHome: Quickshell.env("XDG_CONFIG_HOME") || Quickshell.env("HOME") + "/.config"
    readonly property string path: configHome + "/qshell/niri.kdl"
    readonly property bool settingsReady: !Features.windowPlacement || Config.ready
    readonly property string themeText: Features.niriTheme ? NiriThemeLib.text({
        active: Theme.niriSwitcherHighlight,
        urgent: Theme.niriSwitcherUrgent,
        radius: Theme.niriSwitcherRadius,
        padding: Theme.niriSwitcherPadding
    }) : ""
    readonly property string floatingText: {
        if (!Features.windowPlacement)
            return "";
        const apps = Config.values.windowPlacement.floatingApps.map(id => [id, DesktopEntries.heuristicLookup(id)?.startupClass]);
        const rules = Placement.floatingRulesText(apps);
        return rules === "" ? "" : "\n// Open floating (QShell window placement settings).\n" + rules;
    }
    readonly property string text: themeText + floatingText
    property bool checked: false

    onTextChanged: write.restart()
    onSettingsReadyChanged: if (settingsReady) write.restart()

    FileView {
        id: file

        path: root.path
        printErrors: false
        atomicWrites: true
        onLoaded: {
            root.checked = true;
            write.restart();
        }
        onLoadFailed: {
            root.checked = true;
            write.restart();
        }
        onSaveFailed: error => console.warn("niri theme: cannot write", root.path + ":", FileViewError.toString(error))
    }

    Timer {
        id: write

        interval: 300
        onTriggered: {
            if (root.checked && root.settingsReady && file.text() !== root.text)
                makeDir.running = true;
        }
    }

    Process {
        id: makeDir

        command: ["install", "-d", root.configHome + "/qshell"]
        onExited: code => {
            if (code === 0)
                file.setText(root.text);
            else
                console.warn("niri theme: cannot create", root.configHome + "/qshell");
        }
    }
}
