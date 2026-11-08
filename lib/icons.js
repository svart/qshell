// App icon files, picked for quality. Qt's theme loader takes the installed
// size *nearest* to the request and scales it, so a 72 px icon with 64 and
// 128 px files comes from the 64 px one, scaled up. Here: the theme order
// first, then in a theme an SVG, else the smallest PNG at least the target
// size (scaled down), else the largest; /usr/share/pixmaps last.
.pragma library

// `<data dir>/icons/<theme>` for each theme in each data dir, the user's
// data dir first (freedesktop icon theme and base dir specs).
function themeDirs(dataHome, dataDirs, themes) {
    const bases = [dataHome].concat((dataDirs || "/usr/local/share:/usr/share").split(":").filter(d => d !== ""));
    const out = [];
    for (const b of bases) {
        for (const t of themes)
            out.push(b + "/icons/" + t);
    }
    return out;
}

// An icon file path → { name, theme, size (px, 0 = unknown), scalable,
// path }, or null for a symbolic (one-color) icon or another file.
function parseIconPath(path) {
    const file = path.slice(path.lastIndexOf("/") + 1);
    const dot = file.lastIndexOf(".");
    if (dot <= 0)
        return null;
    const name = file.slice(0, dot);
    const scalable = file.slice(dot + 1) === "svg";
    if (name.endsWith("-symbolic"))
        return null;
    if (path.startsWith("/usr/share/pixmaps/"))
        return { name: name, theme: "pixmaps", size: 0, scalable: scalable, path: path };
    // <data dir>/icons/<theme>/<size or scalable>/<context>/<file>; any
    // context (apps use devices/, places/ icons too).
    const m = path.match(/\/icons\/([^/]+)\/([^/]+)\/[^/]+(\/[^/]+)?\/[^/]+$/);
    if (!m)
        return null;
    const dir = m[2];
    if (dir === "scalable")
        return { name: name, theme: m[1], size: 0, scalable: true, path: path };
    const sized = dir.match(/^(\d+)x\d+(@(\d+))?$/);
    if (!sized)
        return null;
    const size = Number(sized[1]) * (sized[3] ? Number(sized[3]) : 1);
    return { name: name, theme: m[1], size: size, scalable: false, path: path };
}

// `find` output (one path per line) → name → candidates, in scan order.
function indexIcons(text) {
    const index = {};
    for (const line of text.split("\n")) {
        const c = parseIconPath(line.trim());
        if (!c)
            continue;
        if (!index[c.name])
            index[c.name] = [];
        index[c.name].push(c);
    }
    return index;
}

function bestInTheme(cands, px) {
    const svg = cands.find(c => c.scalable);
    if (svg)
        return svg;
    const big = cands.filter(c => c.size >= px).sort((a, b) => a.size - b.size);
    if (big.length > 0)
        return big[0];
    return cands.slice().sort((a, b) => b.size - a.size)[0];
}

// The best file of one icon's candidates for `px` device pixels, or "".
function bestIcon(cands, px, themes) {
    if (!cands)
        return "";
    for (const t of themes.concat(["pixmaps"])) {
        const inTheme = cands.filter(c => c.theme === t);
        if (inTheme.length > 0)
            return bestInTheme(inTheme, px).path;
    }
    return "";
}

// A file path as a URL for an Image source (spaces, "#" escaped).
function fileUrl(path) {
    return "file://" + path.split("/").map(encodeURIComponent).join("/");
}

// name → best file for every icon in the index.
function bestFiles(index, px, themes) {
    const out = {};
    for (const name of Object.keys(index)) {
        const path = bestIcon(index[name], px, themes);
        if (path !== "")
            out[name] = path;
    }
    return out;
}
