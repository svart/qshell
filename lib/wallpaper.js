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

// The folder that holds a file ("" for no path).
function folderOf(path) {
    const i = path.lastIndexOf("/");
    return i < 0 ? "" : i === 0 ? "/" : path.slice(0, i);
}

// A file path as a URI, as file managers write it (spaces as %20).
function fileUri(path) {
    return "file://" + path.split("/").map(encodeURIComponent).join("/");
}

// Cached thumbnails a file manager may have made for `path` (freedesktop
// thumbnail spec), largest first: x-large (512 px), large (256 px). They
// may not exist; the caller falls back to the next, then the picture.
function thumbnails(path, cacheHome) {
    const name = Qt.md5(fileUri(path)) + ".png";
    return ["x-large", "large"].map(size => fileUri(cacheHome + "/thumbnails/" + size + "/" + name));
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
