// User settings ($XDG_CONFIG_HOME/qshell/config.json): defaults, checks,
// edits. The file holds only what differs from the defaults (plus what the
// settings window wrote); merge() fills in the rest.
.pragma library

const VERSION = 1;
const SCALE_MIN = 60;
const SCALE_MAX = 125;
const SCALE_STEP = 5;
const SCALE_DEFAULT = 100;

function scale(v) {
    return Number.isInteger(v) && v >= SCALE_MIN && v <= SCALE_MAX && v % SCALE_STEP === 0;
}
const INTERNET_IP_MIN_SECONDS = 1;
const INTERNET_IP_MAX_SECONDS = 3600;

function internetIpSeconds(v) {
    return Number.isInteger(v) && v >= INTERNET_IP_MIN_SECONDS && v <= INTERNET_IP_MAX_SECONDS;
}

function minutes(v) {
    return Number.isInteger(v) && v >= 0 && v <= 1440;
}

function bool(v) {
    return typeof v === "boolean";
}

function percent(v) {
    return Number.isInteger(v) && v >= 1 && v <= 100;
}

function level(v) {
    return Number.isInteger(v) && v >= 0 && v <= 100;
}

function celsius(v) {
    return Number.isInteger(v) && v >= 40 && v <= 110;
}

// An IANA zone name ("Europe/Moscow", "Etc/UTC"); whether tzdata has it is
// checked when its offset is read (services/Time.qml).
function zoneId(v) {
    return typeof v === "string" && /^[A-Za-z][A-Za-z0-9_+-]*(\/[A-Za-z0-9_+-]+)+$/.test(v);
}

function zoneIds(v) {
    return Array.isArray(v) && v.every(zoneId) && new Set(v).size === v.length;
}

function appIds(v) {
    return Array.isArray(v) && v.every(id => typeof id === "string" && id.length > 0 && id === id.trim()) && new Set(v).size === v.length;
}

function barMonitors(v) {
    return v === null || (Array.isArray(v) && v.every(monitor =>
        isObject(monitor) && typeof monitor.name === "string" && monitor.name.trim().length > 0
        && (monitor.model === undefined || typeof monitor.model === "string")
        && (monitor.serial === undefined || typeof monitor.serial === "string")));
}

function diskPath(v) {
    return typeof v === "string" && v.startsWith("/") && v === v.trim() && !/[\x00-\x1f\x7f]/.test(v);
}

const SYSTEM_TILES = [
    { key: "cpu", label: "CPU" },
    { key: "gpu", label: "GPU Engines" },
    { key: "memory", label: "Memory" },
    { key: "temperature", label: "Temperature" },
    { key: "network", label: "Network" },
    { key: "diskIo", label: "Disk I/O" },
    { key: "disks", label: "Disks" },
    { key: "processes", label: "Open Process Monitor" }
];

function localOrZone(v) {
    return v === "local" || zoneId(v);
}

function latitude(v) {
    return v === null || (Number.isFinite(v) && Math.abs(v) <= 90);
}

function longitude(v) {
    return v === null || (Number.isFinite(v) && Math.abs(v) <= 180);
}

// Every setting: its default and its check. Minutes count from the last
// input; 0 = never.
const SCHEMA = {
    idle: {
        battery: {
            lockMinutes: [10, minutes],
            screenOffMinutes: [10, minutes],
            suspendMinutes: [40, minutes]
        },
        ac: {
            lockMinutes: [10, minutes],
            screenOffMinutes: [10, minutes],
            suspendMinutes: [0, minutes]
        },
        lockBeforeSleep: [true, bool]
    },
    // Zones added besides local time (IANA names, in the order added); barZone is the one whose time the bar shows ("local" or
    // one of zones; the others go to the calendar).
    clock: {
        zones: [["Europe/Moscow", "Asia/Shanghai"], zoneIds],
        barZone: ["local", localOrZone]
    },
    // Where the bar and the status button change color: temperature (°C)
    // and disk use (%) at or above, battery (%) at or below.
    thresholds: {
        temperature: {
            warning: [70, celsius],
            critical: [80, celsius]
        },
        disk: {
            warning: [80, percent],
            critical: [90, percent]
        },
        battery: {
            warning: [20, percent],
            critical: [10, percent]
        }
    },
    // Opacity of the glass (bar, dropdowns, menus, tooltips, notifications,
    // launcher): 0 clear, 50 Theme's own look, 100 solid
    // (lib/appearance.js glassAlpha).
    appearance: {
        opacity: [50, level],
        scale: [SCALE_DEFAULT, scale],
        barMonitors: [null, barMonitors]
    },
    widgets: {
        agents: {
            enabled: [true, bool]
        },
        internetIp: {
            enabled: [false, bool],
            intervalSeconds: [30, internetIpSeconds]
        }
    },
    systemMonitor: {
        tiles: SYSTEM_TILES.reduce((tiles, tile) => {
            tiles[tile.key] = [true, bool];
            return tiles;
        }, {}),
        hiddenGpuEngines: [[], appIds],
        diskPaths: [["/", "/home"], v => appIds(v) && v.every(diskPath)],
        barDiskPath: ["", v => v === "" || diskPath(v)]
    },
    wallpaper: {
        earth: [false, bool],
        clouds: [false, bool],
        latitude: [null, latitude],
        longitude: [null, longitude],
        timeZone: ["local", localOrZone]
    },
    windowPlacement: {
        apps: [[], appIds],
        floatingApps: [[], appIds]
    }
};

// [lower, higher] settings that must stay in this order. A broken pair
// (a hand edit) gets both defaults.
const ORDERED = [
    ["thresholds.temperature.warning", "thresholds.temperature.critical"],
    ["thresholds.disk.warning", "thresholds.disk.critical"],
    ["thresholds.battery.critical", "thresholds.battery.warning"]
];

function isObject(v) {
    return v !== null && typeof v === "object" && !Array.isArray(v);
}

function mergeLevel(schema, raw, prefix, problems) {
    const out = {};
    for (const key in schema) {
        const rule = schema[key];
        const path = prefix + key;
        const value = isObject(raw) ? raw[key] : undefined;
        if (Array.isArray(rule)) {
            const ok = value !== undefined && rule[1](value);
            if (value !== undefined && !ok)
                problems.push(path + ": " + JSON.stringify(value) + " is not valid, using " + JSON.stringify(rule[0]));
            out[key] = ok ? value : rule[0];
        } else {
            if (value !== undefined && !isObject(value))
                problems.push(path + ": not an object, using the defaults");
            out[key] = mergeLevel(rule, value, path + ".", problems);
        }
    }
    return out;
}

// Settings from the file's object over the defaults:
// { values, problems: ["idle.ac.lockMinutes: -1 is not valid, ...", ...] }.
// Unknown keys are not problems: a newer qshell may have written them.
function merge(raw) {
    const problems = [];
    if (isObject(raw) && raw.version !== undefined && raw.version !== VERSION) {
        problems.push("version " + JSON.stringify(raw.version) + " is not " + VERSION + ", using the defaults");
        raw = {};
    }
    const values = mergeLevel(SCHEMA, raw, "", problems);
    // A pre-scale compact bar was about 80% of the normal bar height.
    if (raw?.appearance?.scale === undefined && raw?.appearance?.compactBar === true)
        values.appearance.scale = 80;
    const placement = values.windowPlacement;
    placement.floatingApps = placement.floatingApps.filter(id => placement.apps.includes(id));
    for (const [low, high] of ORDERED) {
        if (get(values, low) < get(values, high))
            continue;
        problems.push(low + " (" + get(values, low) + ") is not below " + high + " (" + get(values, high) + "), using the defaults for both");
        for (const path of [low, high]) {
            const keys = path.split(".");
            const last = keys.pop();
            get(values, keys.join("."))[last] = get(SCHEMA, path)[0];
        }
    }
    return { values: values, problems: problems };
}

// One value by its path ("idle.ac.lockMinutes"); undefined if missing.
function get(values, path) {
    let node = values;
    for (const key of path.split(".")) {
        if (!isObject(node))
            return undefined;
        node = node[key];
    }
    return node;
}

// The file's object, or null for an empty, broken or non-object file.
function parse(text) {
    try {
        const data = JSON.parse(text);
        return isObject(data) ? data : null;
    } catch (e) {
        return null;
    }
}

// A copy of the file's object with one setting changed ("idle.ac.lockMinutes");
// other keys, unknown ones too, stay.
function set(raw, path, value) {
    const out = JSON.parse(JSON.stringify(isObject(raw) ? raw : {}));
    out.version = VERSION;
    const keys = path.split(".");
    let node = out;
    for (let i = 0; i < keys.length - 1; i++) {
        if (!isObject(node[keys[i]]))
            node[keys[i]] = {};
        node = node[keys[i]];
    }
    node[keys[keys.length - 1]] = value;
    return out;
}

function serialize(raw) {
    return JSON.stringify(raw, null, 2) + "\n";
}
