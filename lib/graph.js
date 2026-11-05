// History buffers and line-graph geometry for the system panel.
.pragma library

// New array with `value` appended, keeping the last `max` values.
function push(history, value, max) {
    const out = history.concat([value]);
    return out.length > max ? out.slice(out.length - max) : out;
}

// Points [x, y] for `values` in a width x height box, newest at the right
// edge, `capacity` samples across the width; values clamped to min..max
// (min at the bottom).
function points(values, min, max, width, height, capacity) {
    if (values.length === 0 || capacity < 2)
        return [];
    const step = width / (capacity - 1);
    const offset = capacity - values.length;
    return values.map((v, i) => {
        const t = (Math.max(min, Math.min(max, v)) - min) / (max - min);
        return [(offset + i) * step, height - t * height];
    });
}

// Top of a shared scale for several series: the largest value, at least
// `floor` (so near-idle values stay near the bottom).
function scaleMax(series, floor) {
    return series.reduce((m, values) => values.reduce((a, b) => Math.max(a, b), m), floor);
}
