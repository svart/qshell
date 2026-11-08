import QtQuick
import QtTest
import "../lib/apps.js" as Apps

TestCase {
    name: "Apps"

    // Shaped like Quickshell's DesktopEntry (what the probe printed).
    function entry(extra) {
        return Object.assign({
            id: "org.gnome.Nautilus",
            name: "Files",
            genericName: "",
            comment: "Access and organize files",
            icon: "org.gnome.Nautilus",
            keywords: ["folder", "Manager", "nautilus"],
            command: ["nautilus", "--new-window"],
            runInTerminal: false,
            workingDirectory: "",
            actions: []
        }, extra || {});
    }

    function test_appItem() {
        const items = Apps.entryItems([entry()]);
        compare(items.length, 1);
        const it = items[0];
        compare(it.key, "org.gnome.Nautilus");
        compare(it.title, "Files");
        compare(it.subtitle, "Access and organize files", "comment when there is no generic name");
        compare(it.icon, "org.gnome.Nautilus");
        compare(it.kind, "app");
        compare(it.hideWhenEmpty, false);
        compare(it.titleRequired, false);
        compare(it.terms, ["folder", "manager", "nautilus", "org.gnome.nautilus"], "lower case, no duplicates");
    }

    function test_genericNameIsSubtitleAndTerm() {
        const it = Apps.entryItems([entry({ id: "firefox", name: "Firefox", genericName: "Web Browser", keywords: [] })])[0];
        compare(it.subtitle, "Web Browser");
        compare(it.terms, ["web browser"], "an id equal to the title is not a term");
    }

    function test_subtitleNeverRepeatsTitle() {
        const it = Apps.entryItems([entry({ name: "Volume Control", genericName: "Volume Control", comment: "Adjust the volume level" })])[0];
        compare(it.subtitle, "Adjust the volume level");
    }

    function test_actions() {
        const e = entry({
            id: "firefox",
            name: "Firefox",
            command: ["/usr/lib/firefox/firefox"],
            actions: [
                { id: "new-window", name: "New Window", icon: "", command: ["/usr/lib/firefox/firefox", "--new-window"] },
                { id: "same", name: "Open", icon: "", command: ["/usr/lib/firefox/firefox"] },
                { id: "empty", name: "Broken", icon: "", command: [] },
                { id: "private", name: "New Private Window", icon: "private-icon", command: ["/usr/lib/firefox/firefox", "--private-window"] }
            ]
        });
        const items = Apps.entryItems([e]);
        compare(items.map(i => i.key), ["firefox", "firefox#new-window", "firefox#private"], "no copy of the main command, none without one");
        const priv = items[2];
        compare(priv.title, "New Private Window");
        compare(priv.subtitle, "Firefox");
        compare(priv.icon, "private-icon");
        compare(items[1].icon, e.icon, "the app's icon when the action has none");
        compare(priv.kind, "action");
        compare(priv.hideWhenEmpty, true);
        compare(priv.titleRequired, true);
        compare(priv.terms, ["firefox"]);
        compare(priv.command, ["/usr/lib/firefox/firefox", "--private-window"]);
        compare(priv.terminal, false);
        compare(priv.directory, "");
    }

    function test_terminalAndDirectoryCopied() {
        const it = Apps.entryItems([entry({ runInTerminal: true, workingDirectory: "/srv" })])[0];
        compare(it.terminal, true);
        compare(it.directory, "/srv");
        compare(it.entry, undefined, "no reference to the entry object");
    }

    function test_launchArgv() {
        compare(Apps.launchArgv(["firefox"], false, "", ["alacritty", "-e"]), ["firefox"]);
        compare(Apps.launchArgv(["htop"], true, "", ["alacritty", "-e"]), ["alacritty", "-e", "htop"]);
        compare(Apps.launchArgv(["make"], true, "/w d", ["alacritty", "-e"]), ["sh", "-c", 'cd -- "$1" && shift && exec "$@"', "sh", "/w d", "alacritty", "-e", "make"], "directory as an argument, never in the script");
        compare(Apps.launchArgv([], false, "", ["alacritty", "-e"]), []);
    }

    function test_iconSource() {
        compare(Apps.iconSource("/opt/app/icon.png"), "file:///opt/app/icon.png");
        compare(Apps.iconSource("firefox"), "");
        compare(Apps.iconSource(""), "");
    }
}
