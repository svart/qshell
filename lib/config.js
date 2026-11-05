// User settings ($XDG_CONFIG_HOME/qshell/config.json): defaults, checks,
// edits. The file holds only what differs from the defaults (plus what the
// settings window wrote); merge() fills in the rest.
.pragma library

const VERSION = 1;

function minutes(v) {
    return Number.isInteger(v) && v >= 0 && v <= 1440;
}

function bool(v) {
    return typeof v === "boolean";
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
    lock: {
        background: ["wallpaper", v => v === "wallpaper" || v === "color"],
        color: ["000000", v => typeof v === "string" && /^[0-9a-fA-F]{6}$/.test(v)],
        showKeyboardLayout: [true, bool],
        showFailedAttempts: [true, bool],
        showCapsLock: [true, bool],
        ignoreEmptyPassword: [true, bool]
    }
};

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
    return { values: mergeLevel(SCHEMA, raw, "", problems), problems: problems };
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
