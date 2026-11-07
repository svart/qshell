// Where a dropdown hangs under its bar button. The button's highlight
// becomes a tab that flows into the panel through concave fillets, so a
// side of the panel needs `room` px (fillet + panel corner) beside the tab.
.pragma library

// tabX, tabWidth: the button in screen (= bar window) x. Centered under
// the tab, kept `margin` px from the screen edges. A side with less than
// `room` px beside the tab lines up with the tab edge instead ("flush":
// one straight side, no fillet, no panel corner there).
// Returns { x, leftFlush, rightFlush }.
function place(tabX, tabWidth, panelWidth, screenWidth, margin, room) {
    const tabRight = tabX + tabWidth;
    let x = Math.round(tabX + (tabWidth - panelWidth) / 2);
    x = Math.max(margin, Math.min(x, screenWidth - margin - panelWidth));
    let leftFlush = x > tabX - room;
    let rightFlush = x + panelWidth < tabRight + room;
    if (leftFlush && !rightFlush) {
        x = tabX;
        rightFlush = x + panelWidth < tabRight + room;
    } else if (rightFlush && !leftFlush) {
        x = tabRight - panelWidth;
        leftFlush = x > tabX - room;
    }
    return {
        x: x,
        leftFlush: leftFlush,
        rightFlush: rightFlush
    };
}

// Outlines as SVG path data, stroked 1 px wide: lines on half pixels.
// Arcs with sweep 0 turn counterclockwise on screen, 1 clockwise.

// The sheet, w × h: sides and bottom, the top open (a fill closes along
// it). A top corner curves up into the bar's bottom line at y 0; a flush
// side runs straight up to it.
function sheetPath(w, h, r, leftFlush, rightFlush) {
    const L = 0.5, R = w - 0.5, B = h - 0.5;
    let d = leftFlush ? `M ${L} 0` : `M ${L + r} 0 A ${r} ${r} 0 0 0 ${L} ${r}`;
    d += ` L ${L} ${B - r} A ${r} ${r} 0 0 0 ${L + r} ${B} L ${R - r} ${B} A ${r} ${r} 0 0 0 ${R} ${B - r}`;
    d += rightFlush ? ` L ${R} 0` : ` L ${R} ${r} A ${r} ${r} 0 0 0 ${R - r} 0`;
    return d;
}

// The tab, drawn on the bar from the button's top (y 0) to the bar's
// bottom edge (y h); the button spans x f…f+tabWidth, the fillets of
// radius f take the f px on each side. Rounded top corners (radius rt),
// sides down to the fillets, which turn out into the bar's bottom line
// (y h - 0.5) up to x 0 and x tabWidth + 2f. A flush side runs straight
// down to h. closed: also close along the bottom edge, for the fill.
function tabPath(tabWidth, h, f, rt, leftFlush, rightFlush, closed) {
    const w = tabWidth + 2 * f;
    const L = f + 0.5, R = f + tabWidth - 0.5, B = h - 0.5;
    let d = leftFlush ? `M ${L} ${h}` : `M 0 ${B} L 0.5 ${B} A ${f} ${f} 0 0 0 ${L} ${B - f}`;
    d += ` L ${L} ${rt + 0.5} A ${rt} ${rt} 0 0 1 ${L + rt} 0.5 L ${R - rt} 0.5 A ${rt} ${rt} 0 0 1 ${R} ${rt + 0.5}`;
    d += rightFlush ? ` L ${R} ${h}` : ` L ${R} ${B - f} A ${f} ${f} 0 0 0 ${R + f} ${B} L ${w} ${B}`;
    if (closed)
        d += ` L ${rightFlush ? R : w} ${h} L ${leftFlush ? L : 0} ${h} Z`;
    return d;
}
