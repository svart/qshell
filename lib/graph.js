// History buffers and line-graph geometry for the system panel.
.pragma library

// New array with `value` appended, keeping the last `max` values.
function push(history, value, max) {
    const out = history.concat([value]);
    return out.length > max ? out.slice(out.length - max) : out;
}

// y of `value` in a box `height` high: min at the bottom, max at the top,
// clamped to min..max.
function valueY(value, min, max, height) {
    const t = (Math.max(min, Math.min(max, value)) - min) / (max - min);
    return height - t * height;
}

// Points [x, y] for `values` in a width x height box, newest at the right
// edge, `capacity` samples across the width.
function points(values, min, max, width, height, capacity) {
    if (values.length === 0 || capacity < 2)
        return [];
    const step = width / (capacity - 1);
    const offset = capacity - values.length;
    return values.map((v, i) => [(offset + i) * step, valueY(v, min, max, height)]);
}

// The largest value of several series; 0 when all are empty.
function peak(series) {
    return series.reduce((m, values) => values.reduce((a, b) => Math.max(a, b), m), 0);
}

// Top of a scale from `min` shared by several series: the largest value
// lands at `fill` (0..1) of the height. At least `floor`, so near-idle
// values stay near the bottom instead of filling the graph.
function scaleMax(series, min, floor, fill) {
    return Math.max(floor, min + (Math.max(min, peak(series)) - min) / fill);
}

// Part of a graph `height` high where its highest value may sit so that a
// label `room` high fits above it: `fill` (0..1), lower for a short graph.
function fillBelowLabel(height, room, fill) {
    return Math.min(fill, (height - room) / height);
}

// The dashed lines a graph `height` high over min..max shows, so that it
// stays readable: [{ value, level, peak }], lowest first.
// - The highest value of all series (peak: true), unless the graph is
//   flat: highest and lowest within `gap` px, the line would lie on the
//   curve.
// - Of `thresholds` ([{ name, value }]), only the highest one the peak
//   reached, unless within `gap` px of the peak. So no threshold line is
//   ever above the peak line, where its label is.
// `level` is the name of the highest threshold reached, or "".
function markLines(series, min, max, height, thresholds, gap) {
    const all = [].concat.apply([], series);
    if (all.length === 0)
        return [];
    const top = Math.max.apply(null, all);
    const low = Math.min.apply(null, all);
    const px = (a, b) => valueY(a, min, max, height) - valueY(b, min, max, height);
    const reached = thresholds.filter(t => top >= t.value).sort((a, b) => b.value - a.value)[0] || null;
    const level = reached ? reached.name : "";
    const lines = [];
    if (reached && px(reached.value, top) >= gap)
        lines.push({ value: reached.value, level: level, peak: false });
    if (px(low, top) >= gap)
        lines.push({ value: top, level: level, peak: true });
    return lines;
}

// Horizontal strips { top, bottom, color } of a graph `height` high, from
// the bottom up: `baseColor` below the lowest band, then each band's color
// above its value (bands: [{ value, color }]). A band outside min..max
// gives an empty strip.
function bandLayers(bands, baseColor, min, max, height) {
    const sorted = bands.slice().sort((a, b) => a.value - b.value);
    const layers = [];
    let bottom = height;
    let color = baseColor;
    for (const band of sorted) {
        const y = valueY(band.value, min, max, height);
        layers.push({ top: y, bottom: bottom, color: color });
        bottom = y;
        color = band.color;
    }
    layers.push({ top: 0, bottom: bottom, color: color });
    return layers;
}
