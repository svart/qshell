// Helpers for drawing DBus menus (tray menus).
.pragma library

// Drop leading, trailing and repeated separators, as Qt and GTK menus do.
// Apps such as blueman leave separators around hidden items.
function collapseSeparators(entries) {
    const out = [];
    for (const e of entries) {
        if (e.isSeparator && (out.length === 0 || out[out.length - 1].isSeparator))
            continue;
        out.push(e);
    }
    while (out.length > 0 && out[out.length - 1].isSeparator)
        out.pop();
    return out;
}
