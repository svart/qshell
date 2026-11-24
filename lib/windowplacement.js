// Window geometry uses logical pixels and output-local tile positions.
.pragma library

function matchesApp(apps, appId, desktopId) {
    return typeof appId === "string" && appId.length > 0 && (apps.includes(appId) || apps.includes(desktopId));
}

function floatingRulesText(apps) {
    const rules = [];
    for (const aliases of apps) {
        const ids = Array.from(new Set(aliases.filter(id => id && !/[\u0000-\u001f\u007f]/.test(id))));
        if (ids.length === 0)
            continue;
        const pattern = "^(" + ids.map(id => id.replace(/[$.*+?^{}()|[\]\\]/g, "\\$&")).join("|") + ")$";
        rules.push("window-rule {\n    match app-id=" + JSON.stringify(pattern) + "\n    open-floating true\n}\n");
    }
    return rules.join("\n");
}

function pair(values, positive) {
    return Array.isArray(values) && values.length === 2 && values.every(value => Number.isFinite(value) && (!positive || value > 0));
}

function monitorFor(window, workspaces, screens) {
    const output = workspaces[window.workspace_id]?.output;
    return screens.find(screen => screen.name === output);
}

function findMonitor(saved, screens) {
    // Prefer monitor identity if Qt knows it. A connector can be reused by
    // a different monitor or renamed when the same monitor changes docks.
    const sameIdentity = screen => saved.serial && screen.serial === saved.serial && screen.model === saved.model;
    const sameConnector = screens.find(screen => screen.name === saved.name);
    if (sameConnector && (!saved.serial || !sameConnector.serial || sameIdentity(sameConnector)))
        return sameConnector;
    const matches = screens.filter(sameIdentity);
    return matches.length === 1 ? matches[0] : undefined;
}

function sample(window, monitor) {
    const size = window.layout?.window_size;
    if (!monitor || !pair(size, true))
        return null;
    if (!window.is_floating)
        return window.layout.pos_in_scrolling_layout ? { monitor, size } : null;
    const position = window.layout.tile_pos_in_workspace_view;
    return pair(position, false) ? { monitor, size, position } : null;
}

function readRecords(text) {
    const records = new Map();
    let data;
    try {
        data = JSON.parse(text);
    } catch (e) {
        return records;
    }
    if (data?.version !== 1 || !data.apps || typeof data.apps !== "object")
        return records;
    for (const [app, modes] of Object.entries(data.apps)) {
        const entry = {};
        for (const mode of ["floating", "tiled"]) {
            const saved = modes?.[mode];
            const monitor = saved?.monitor;
            if (typeof monitor?.name === "string" && pair([monitor.width, monitor.height], true) && pair(saved.size, true) && (mode === "tiled" || pair(saved.position, false)))
                entry[mode] = saved;
        }
        if (entry.tiled || entry.floating)
            records.set(app, entry);
    }
    return records;
}

function serialize(records) {
    const apps = Object.create(null);
    for (const [app, modes] of records)
        apps[app] = modes;
    return JSON.stringify({ version: 1, apps }, null, 2) + "\n";
}

function plan(saved, current, screens, mode, firstTiling) {
    if (!saved)
        return firstTiling ? { output: current.name, size: ["50%", "70%"], center: true } : null;

    const preferred = findMonitor(saved.monitor, screens);
    const target = preferred || current;
    const fit = !preferred || target.width !== saved.monitor.width || target.height !== saved.monitor.height;
    const scale = [target.width / saved.monitor.width, target.height / saved.monitor.height];
    const bounds = [target.width, target.height];
    const size = saved.size.map((value, i) => {
        const pixels = fit ? Math.min(bounds[i], value * scale[i]) : value;
        return String(Math.max(1, Math.round(pixels)));
    });
    return {
        output: target.name,
        size,
        position: mode === "floating" ? saved.position.map((value, i) => fit ? value * scale[i] : value) : undefined,
        fit,
        center: mode === "tiled"
    };
}

function ownsColumn(window, windows) {
    const col = window.layout?.pos_in_scrolling_layout?.[0];
    return col !== undefined && !windows.some(other => other.id !== window.id && other.workspace_id === window.workspace_id && !other.is_floating && other.layout?.pos_in_scrolling_layout?.[0] === col);
}

function moveDelta(position, layout, monitor, fit) {
    const current = layout?.tile_pos_in_workspace_view;
    if (!pair(current, false) || (fit && !pair(layout.tile_size, true)))
        return null;
    const bounds = [monitor.width, monitor.height];
    const delta = position.map((value, i) => {
        const destination = fit ? Math.max(0, Math.min(bounds[i] - layout.tile_size[i], value)) : value;
        return Math.round((destination - current[i]) * 1000) / 1000;
    });
    return delta.some(value => Math.abs(value) >= 0.5) ? delta : null;
}
