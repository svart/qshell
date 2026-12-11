.pragma library

function modeName(mode) {
    return mode ? mode.width + "x" + mode.height + "@" + mode.refresh_millihz / 1000 : null;
}

function matches(matcher, output) {
    return Object.keys(matcher).every(key => matcher[key] == null
        || matcher[key] === (output[key] ?? "Unknown"));
}

function connected(entry, outputs) {
    const candidates = outputs.filter(output => matches(entry.match, output));
    return candidates.length === 1 ? candidates[0] : null;
}

function leavesOutputEnabled(entries, outputs) {
    return outputs.some(output => {
        const entry = entries.find(candidate => connected(candidate, outputs) === output);
        return entry?.enabled ?? output.logical != null;
    });
}

function appliedSavedProfile(status) {
    if (status?.trial || !status?.selected_profile || !status.last_apply?.success
        || status.last_apply.profile !== status.selected_profile
        || (!status.auto_apply && status.manual_profile !== status.selected_profile))
        return null;
    return status.profiles.find(item => item.name === status.selected_profile && item.matches)?.profile ?? null;
}

function fromOutputs(outputs, profiles, appliedProfile) {
    const priority = profiles.length > 0
        ? Math.max(-2147483648, Math.min(...profiles.map(item => item.profile.priority)) - 1) : 0;
    const configured = new Map((appliedProfile?.outputs ?? []).map(entry => [connected(entry, outputs), entry]));
    // Align saved positions with the origin used by the live, enabled outputs.
    const anchor = outputs.find(output => output.logical && configured.get(output)?.position);
    const savedOrigin = configured.get(anchor)?.position;
    const dx = anchor ? anchor.logical.x - savedOrigin.x : 0;
    const dy = anchor ? anchor.logical.y - savedOrigin.y : 0;
    return {
        name: "Current layout",
        enabled: true,
        priority,
        outputs: outputs.map(output => {
            const identity = {make: output.make, model: output.model, serial: output.serial};
            const matcher = identity.serial && outputs.filter(candidate => matches(identity, candidate)).length === 1
                ? identity : {connector: output.connector};
            const logical = output.logical;
            const saved = configured.get(output);
            const off = !logical && saved?.enabled === false ? saved : null;
            return {
                match: matcher,
                enabled: logical != null,
                mode: off?.mode ?? modeName(output.modes[output.current_mode]),
                position: logical ? {x: logical.x, y: logical.y}
                    : off?.position ? {x: off.position.x + dx, y: off.position.y + dy} : null,
                scale: logical?.scale ?? off?.scale ?? null,
                transform: logical?.transform ?? off?.transform ?? null,
                vrr: output.vrr_supported && logical ? output.vrr_enabled : off?.vrr ?? null
            };
        })
    };
}

function display(entry, live, index) {
    const logical = live?.logical;
    const activeMode = logical ? live.modes[live.current_mode] : null;
    const preferredMode = live?.modes.find(candidate => candidate.is_preferred) ?? live?.modes[0];
    const mode = entry.mode ?? modeName(activeMode ?? preferredMode);
    const scale = entry.scale ?? logical?.scale ?? 1;
    const transform = entry.transform ?? logical?.transform ?? "normal";
    const rotated = transform.endsWith("90") || transform.endsWith("270");
    const numbers = mode?.match(/^(\d+)x(\d+)/);
    const sameMode = entry.mode == null || entry.mode === modeName(activeMode)
        || (activeMode && entry.mode === activeMode.width + "x" + activeMode.height);
    const useLogical = logical && (numbers == null
        || (sameMode && scale === logical.scale && transform === logical.transform));
    const width = numbers ? Math.round(Number(numbers[rotated ? 2 : 1]) / scale) : 1280;
    const height = numbers ? Math.round(Number(numbers[rotated ? 1 : 2]) / scale) : 720;
    return {
        label: live?.connector ?? entry.match.connector ?? entry.match.model ?? entry.match.description ?? "Monitor",
        connector: live?.connector ?? null,
        enabled: entry.enabled ?? logical != null,
        connected: live != null,
        x: entry.position?.x ?? logical?.x ?? index * 1280,
        y: entry.position?.y ?? logical?.y ?? 0,
        width: useLogical ? logical.width : Math.max(1, width),
        height: useLogical ? logical.height : Math.max(1, height)
    };
}

function sameLayout(left, right) {
    return left.length === right.length && left.every((output, index) => {
        const other = right[index];
        return output.connector === other.connector && output.description === other.description
            && JSON.stringify(output.logical) === JSON.stringify(other.logical)
            && modeName(output.modes[output.current_mode]) === modeName(other.modes[other.current_mode]);
    });
}

function overlappingDisplays(displays) {
    return displays.map((display, index) => display.enabled && display.connected
        && displays.some((other, otherIndex) => index !== otherIndex && other.enabled && other.connected
            && display.x < other.x + other.width && other.x < display.x + display.width
            && display.y < other.y + other.height && other.y < display.y + display.height));
}

function layoutBounds(displays) {
    if (displays.length === 0)
        return {x: 0, y: 0, width: 1, height: 1};
    const x = Math.min(...displays.map(rect => rect.x));
    const y = Math.min(...displays.map(rect => rect.y));
    return {
        x: x,
        y: y,
        width: Math.max(...displays.map(rect => rect.x + rect.width)) - x,
        height: Math.max(...displays.map(rect => rect.y + rect.height)) - y
    };
}

function snap(position, dimension, others, offset, size, tolerance) {
    let move = {position: Math.round(position), guide: null};
    let bestDistance = tolerance;
    for (const other of others) {
        if (!other.enabled || !other.connected)
            continue;
        const start = other[offset];
        const span = other[size];
        for (const guide of [start, start + span / 2, start + span]) {
            for (const anchor of [0, dimension / 2, dimension]) {
                const candidate = guide - anchor;
                const distance = Math.abs(candidate - position);
                if (distance <= tolerance && (move.guide === null || distance < bestDistance)) {
                    move = {position: Math.round(candidate), guide: guide};
                    bestDistance = distance;
                }
            }
        }
    }
    return move;
}
