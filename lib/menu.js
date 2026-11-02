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

// Screen x of a top-level menu dropped below its anchor at anchorX: the
// compositor slides it left when it would cross the right screen edge.
function dropX(anchorX, width, screenWidth) {
    return Math.max(0, Math.min(anchorX, screenWidth - width));
}

// Side of a submenu next to its parent menu (screen x and width of the
// parent's card), as GTK and macOS do it: right while it fits; once a menu
// opened to the left, its submenus keep going left while they fit, so a
// submenu never covers the menu it came from. When neither side fits, it
// keeps the preferred side and the compositor slides it onto the screen.
// Returns { left, x } with x the submenu's estimated screen x.
function cascade(parentX, parentWidth, width, screenWidth, parentLeft) {
    const rightX = parentX + parentWidth;
    const leftX = parentX - width;
    const fitsRight = rightX + width <= screenWidth;
    const fitsLeft = leftX >= 0;
    const left = parentLeft ? fitsLeft || !fitsRight : fitsLeft && !fitsRight;
    return {
        left: left,
        x: left ? Math.max(0, leftX) : Math.min(rightX, screenWidth - width)
    };
}
