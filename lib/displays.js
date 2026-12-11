.pragma library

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

function barMonitors(monitors, outputNames) {
    if (outputNames === null)
        return monitors;
    const selected = monitors.filter(monitor => outputNames.includes(monitor.name));
    return selected.length > 0 ? selected : monitors.slice(0, 1);
}
