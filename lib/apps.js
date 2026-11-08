// Applications for the launcher: desktop entries → launcher items
// (lib/launcher.js), and the command line that starts one.
.pragma library

function lowerTerms(values, title) {
    const t = title.toLowerCase();
    const out = [];
    for (const v of values) {
        const s = (v || "").trim().toLowerCase();
        if (s !== "" && s !== t && !out.includes(s))
            out.push(s);
    }
    return out;
}

function sameCommand(a, b) {
    return a.length === b.length && a.every((x, i) => x === b[i]);
}

// One item per entry and one per action that runs something else.
// `command`, `terminal` and `directory` are what launching needs (copied:
// the entry object goes away when Quickshell rescans). Entries come from
// DesktopEntries.applications (no Hidden or NoDisplay ones).
function entryItems(entries) {
    const out = [];
    for (const e of entries) {
        const command = Array.from(e.command || []);
        out.push({
            key: e.id,
            title: e.name,
            subtitle: (e.genericName !== e.name && e.genericName) || e.comment || "",
            icon: e.icon,
            terms: lowerTerms([e.genericName].concat(Array.from(e.keywords || []), [e.id]), e.name),
            kind: "app",
            hideWhenEmpty: false,
            titleRequired: false,
            command: command,
            terminal: e.runInTerminal === true,
            directory: e.workingDirectory || ""
        });
        for (const a of e.actions || []) {
            const ac = Array.from(a.command || []);
            if (ac.length === 0 || sameCommand(ac, command))
                continue;
            out.push({
                key: e.id + "#" + a.id,
                title: a.name,
                subtitle: e.name,
                icon: a.icon || e.icon,
                terms: lowerTerms([e.name], a.name),
                kind: "action",
                hideWhenEmpty: true,
                titleRequired: true,
                command: ac,
                terminal: e.runInTerminal === true,
                directory: e.workingDirectory || ""
            });
        }
    }
    return out;
}

// The argv to spawn: in `terminal` (["alacritty", "-e"]) for Terminal=true
// apps, in `workingDirectory` when the entry sets Path=. The directory goes
// in as an argument, never into the script text.
function launchArgv(command, runInTerminal, workingDirectory, terminal) {
    if (command.length === 0)
        return [];
    let argv = runInTerminal ? terminal.concat(command) : command.slice();
    if (workingDirectory)
        argv = ["sh", "-c", 'cd -- "$1" && shift && exec "$@"', "sh", workingDirectory].concat(argv);
    return argv;
}

// An Icon= that is a file path, as an image source; "" for a theme icon
// name (resolve it with Quickshell.iconPath).
function iconSource(icon) {
    return icon && icon.startsWith("/") ? "file://" + icon : "";
}
