// Wallpaper path helpers.
.pragma library

// Absolute file path from user input: "~/..." expands to home, "file://"
// is stripped; relative paths give "" (the shell has no useful cwd).
function expandPath(input, home) {
    let p = input.trim();
    if (p.startsWith("file://"))
        p = p.slice("file://".length);
    if (p.startsWith("~/"))
        p = home + p.slice(1);
    return p.startsWith("/") ? p : "";
}

function serializeState(path) {
    return JSON.stringify({ version: 1, path: path });
}

// Saved path, or "" for a missing or unreadable state file.
function parseState(text) {
    try {
        const data = JSON.parse(text);
        return data && data.version === 1 && typeof data.path === "string" ? data.path : "";
    } catch (e) {
        return "";
    }
}
